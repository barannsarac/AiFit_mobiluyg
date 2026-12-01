import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../data/models/program_exercise.dart';
import '../data/models/set_log.dart';
import '../data/models/workout_log.dart';
import '../data/models/workout_program.dart';
import '../data/workout_repository.dart';
import 'workout_session_service.dart';

/// Oturumdaki tek bir set.
class SessionSet {
  const SessionSet({
    required this.setNumber,
    required this.reps,
    this.weightKg,
    this.completed = false,
    this.setLogId,
  });

  final int setNumber;
  final int reps;
  final double? weightKg;
  final bool completed;

  /// Veritabanındaki set_logs satırı (tamamlandıysa).
  final String? setLogId;

  SessionSet copyWith({
    int? reps,
    double? weightKg,
    bool clearWeight = false,
    bool? completed,
    String? setLogId,
    bool clearSetLogId = false,
  }) {
    return SessionSet(
      setNumber: setNumber,
      reps: reps ?? this.reps,
      weightKg: clearWeight ? null : (weightKg ?? this.weightKg),
      completed: completed ?? this.completed,
      setLogId: clearSetLogId ? null : (setLogId ?? this.setLogId),
    );
  }
}

/// Oturumdaki bir hareket ve setleri.
class SessionExercise {
  const SessionExercise({required this.item, required this.sets});

  final ProgramExercise item;
  final List<SessionSet> sets;

  int get completedCount => sets.where((s) => s.completed).length;
  bool get allDone => sets.every((s) => s.completed);
  int get nextSetIndex => sets.indexWhere((s) => !s.completed);

  SessionExercise withSet(int index, SessionSet set) =>
      SessionExercise(item: item, sets: [...sets]..[index] = set);
}

class WorkoutSessionState {
  const WorkoutSessionState({
    required this.log,
    required this.program,
    required this.exercises,
    required this.currentIndex,
    this.restEndsAt,
    this.restTotalSec = 0,
  });

  final WorkoutLog log;
  final ProgramDetail program;
  final List<SessionExercise> exercises;
  final int currentIndex;

  /// Dinlenme sayacının biteceği an (null = dinlenme yok).
  final DateTime? restEndsAt;
  final int restTotalSec;

  SessionExercise get current => exercises[currentIndex];
  bool get isFirst => currentIndex == 0;
  bool get isLast => currentIndex == exercises.length - 1;
  bool get isResting => restEndsAt != null;
  int get completedSets =>
      exercises.fold(0, (sum, e) => sum + e.completedCount);
  int get totalSets => exercises.fold(0, (sum, e) => sum + e.sets.length);
  bool get allDone => exercises.every((e) => e.allDone);

  WorkoutSessionState copyWith({
    List<SessionExercise>? exercises,
    int? currentIndex,
    DateTime? restEndsAt,
    bool clearRest = false,
    int? restTotalSec,
  }) {
    return WorkoutSessionState(
      log: log,
      program: program,
      exercises: exercises ?? this.exercises,
      currentIndex: currentIndex ?? this.currentIndex,
      restEndsAt: clearRest ? null : (restEndsAt ?? this.restEndsAt),
      restTotalSec: restTotalSec ?? this.restTotalSec,
    );
  }
}

/// Bitmiş bir oturum açılmaya çalışıldığında fırlatılır (özet gösterilir).
class WorkoutAlreadyFinished implements Exception {
  const WorkoutAlreadyFinished();
}

final workoutSessionProvider = AsyncNotifierProvider.autoDispose
    .family<WorkoutSessionController, WorkoutSessionState, String>(
      WorkoutSessionController.new,
    );

class WorkoutSessionController extends AsyncNotifier<WorkoutSessionState> {
  WorkoutSessionController(this.workoutLogId);

  final String workoutLogId;

  static const restIncrementSec = 15;

  WorkoutRepository get _repo => ref.read(workoutRepositoryProvider);

  @override
  Future<WorkoutSessionState> build() async {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) throw const NotSignedInException();
    final repo = ref.watch(workoutRepositoryProvider);

    final log = await repo.fetchWorkoutLog(workoutLogId);
    if (log.isFinished) throw const WorkoutAlreadyFinished();
    if (log.programId == null) {
      throw StateError('Bu antrenmanın programı silinmiş.');
    }

    final results = await Future.wait<Object?>([
      repo.fetchProgramDetail(log.programId!),
      repo.fetchSetLogs(workoutLogId),
    ]);
    final program = results[0]! as ProgramDetail;
    final setLogs = results[1]! as List<SetLog>;
    if (program.exercises.isEmpty) {
      throw StateError('Bu programda hareket yok.');
    }

    final lastValues = await repo.fetchLastSetValues(userId, [
      for (final e in program.exercises) e.exercise.id,
    ], excludeWorkoutLogId: workoutLogId);

    final exercises = [
      for (final pe in program.exercises)
        _buildExercise(
          pe,
          setLogs.where((l) => l.exerciseId == pe.exercise.id).toList(),
          lastValues[pe.exercise.id],
        ),
    ];
    final firstOpen = exercises.indexWhere((e) => !e.allDone);

    return WorkoutSessionState(
      log: log,
      program: program,
      exercises: exercises,
      currentIndex: firstOpen == -1 ? exercises.length - 1 : firstOpen,
    );
  }

  /// Kaydedilmiş setleri yerleştirir; kalanları önceki antrenmandaki
  /// ağırlık/tekrar (yoksa programdaki üst tekrar) ile doldurur.
  SessionExercise _buildExercise(
    ProgramExercise pe,
    List<SetLog> logs,
    LastSetValues? last,
  ) {
    final byNumber = {for (final l in logs) l.setNumber: l};
    final maxLogged = logs.fold(0, (m, l) => math.max(m, l.setNumber));
    final count = math.max(pe.sets, maxLogged);
    return SessionExercise(
      item: pe,
      sets: [
        for (var n = 1; n <= count; n++)
          if (byNumber[n] case final l?)
            SessionSet(
              setNumber: n,
              reps: l.reps ?? pe.repsMax,
              weightKg: l.weightKg,
              completed: l.completed,
              setLogId: l.id,
            )
          else
            SessionSet(
              setNumber: n,
              reps: last?.reps ?? pe.repsMax,
              weightKg: last?.weightKg,
            ),
      ],
    );
  }

  WorkoutSessionState get _s => state.requireValue;

  void _emit(WorkoutSessionState s) {
    if (ref.mounted) state = AsyncData(s);
  }

  /// Mevcut hareketin sıradaki setini tamamlar.
  Future<void> completeNextSet() async {
    final index = _s.current.nextSetIndex;
    if (index == -1) return;
    await _complete(_s.currentIndex, index);
  }

  /// Bir setin tamamlandı işaretini değiştirir.
  Future<void> toggleSet(int setIndex) async {
    final set = _s.current.sets[setIndex];
    if (set.completed) {
      await _uncomplete(_s.currentIndex, setIndex);
    } else {
      await _complete(_s.currentIndex, setIndex);
    }
  }

  Future<void> _complete(int exIndex, int setIndex) async {
    final before = _s;
    final ex = before.exercises[exIndex];
    final set = ex.sets[setIndex];

    final exercises = [...before.exercises]
      ..[exIndex] = ex.withSet(setIndex, set.copyWith(completed: true));
    final updated = before.copyWith(exercises: exercises);
    final rest = ex.item.restSec;
    // Son setin ardından dinlenme gerekmez.
    final startRest = rest > 0 && !updated.allDone;
    _emit(
      startRest
          ? updated.copyWith(
              restEndsAt: DateTime.now().add(Duration(seconds: rest)),
              restTotalSec: rest,
            )
          : updated.copyWith(clearRest: true),
    );

    try {
      final saved = await _repo.addSetLog(
        SetLog(
          workoutLogId: workoutLogId,
          exerciseId: ex.item.exercise.id,
          setNumber: set.setNumber,
          reps: set.reps,
          weightKg: set.weightKg,
        ),
      );
      _replaceSet(exIndex, setIndex, (s) => s.copyWith(setLogId: saved.id));
    } catch (_) {
      _replaceSet(exIndex, setIndex, (s) => s.copyWith(completed: false));
      if (ref.mounted) state = AsyncData(_s.copyWith(clearRest: true));
      rethrow;
    }
  }

  Future<void> _uncomplete(int exIndex, int setIndex) async {
    final set = _s.exercises[exIndex].sets[setIndex];
    _replaceSet(
      exIndex,
      setIndex,
      (s) => s.copyWith(completed: false, clearSetLogId: true),
    );
    try {
      if (set.setLogId != null) await _repo.deleteSetLog(set.setLogId!);
    } catch (_) {
      _replaceSet(exIndex, setIndex, (_) => set);
      rethrow;
    }
  }

  /// Bir setin tekrar/ağırlığını değiştirir (tamamlanmışsa veritabanında da).
  Future<void> editSet(
    int setIndex, {
    required int reps,
    double? weightKg,
  }) async {
    final exIndex = _s.currentIndex;
    final set = _s.current.sets[setIndex];
    _replaceSet(
      exIndex,
      setIndex,
      (s) => s.copyWith(
        reps: reps,
        weightKg: weightKg,
        clearWeight: weightKg == null,
      ),
    );
    if (set.completed && set.setLogId != null) {
      try {
        await _repo.updateSetLog(set.setLogId!, reps: reps, weightKg: weightKg);
      } catch (_) {
        _replaceSet(exIndex, setIndex, (_) => set);
        rethrow;
      }
    }
  }

  void _replaceSet(
    int exIndex,
    int setIndex,
    SessionSet Function(SessionSet) f,
  ) {
    if (!ref.mounted || !state.hasValue) return;
    final s = _s;
    final ex = s.exercises[exIndex];
    final exercises = [...s.exercises]
      ..[exIndex] = ex.withSet(setIndex, f(ex.sets[setIndex]));
    state = AsyncData(s.copyWith(exercises: exercises));
  }

  void addRestTime() {
    final end = _s.restEndsAt;
    if (end == null) return;
    _emit(
      _s.copyWith(
        restEndsAt: end.add(const Duration(seconds: restIncrementSec)),
        restTotalSec: _s.restTotalSec + restIncrementSec,
      ),
    );
  }

  void endRest() {
    if (state.hasValue && _s.isResting) _emit(_s.copyWith(clearRest: true));
  }

  void goTo(int index) {
    if (index < 0 || index >= _s.exercises.length) return;
    _emit(_s.copyWith(currentIndex: index));
  }

  void next() => goTo(_s.currentIndex + 1);
  void previous() => goTo(_s.currentIndex - 1);

  Future<WorkoutTotals> finish() => ref
      .read(workoutSessionServiceProvider)
      .finish(workoutLogId, _s.log.startedAt);

  Future<void> cancel() =>
      ref.read(workoutSessionServiceProvider).cancel(workoutLogId);
}
