import 'package:flutter_test/flutter_test.dart';

import 'package:aifit/core/models/fitness_enums.dart';
import 'package:aifit/core/utils/fitness_calculator.dart';
import 'package:aifit/features/workouts/data/models/workout_program.dart';

void main() {
  final exerciseJson = {
    'id': 'e1',
    'name': 'Düz Bench Press',
    'muscle_group': 'Göğüs',
    'equipment': 'Halter',
    'image_url': 'assets/exercises/bench_press.jpg',
  };

  test('liste sorgusundan hareket sayısı ve ilk hareketin görseli', () {
    final p = WorkoutProgram.fromJson({
      'id': 'p1',
      'name': 'Push Day',
      'category': 'muscle_gain',
      'duration_min': 50,
      'is_template': true,
      'program_exercises': [
        {
          'order_index': 2,
          'exercises': {'image_url': 'assets/b.jpg', 'muscle_group': 'Omuz'},
        },
        {
          'order_index': 1,
          'exercises': {'image_url': 'assets/a.jpg', 'muscle_group': 'Göğüs'},
        },
      ],
    });
    expect(p.exerciseCount, 2);
    expect(p.displayImageUrl, 'assets/a.jpg');
    expect(p.previewMuscleGroup, 'Göğüs');
    expect(p.category, FitnessGoal.muscleGain);
    expect(p.summaryLabel, '2 hareket • 50 dk');
  });

  test('detay sorgusu: hareketler order_index ile sıralanır', () {
    final d = ProgramDetail.fromJson({
      'id': 'p1',
      'name': 'Push Day',
      'category': 'muscle_gain',
      'is_template': false,
      'user_id': 'u1',
      'program_exercises': [
        {
          'id': 'pe2',
          'sets': 3,
          'reps_min': 10,
          'reps_max': 12,
          'rest_sec': 60,
          'order_index': 2,
          'exercises': {...exerciseJson, 'id': 'e2', 'name': 'Yana Açış'},
        },
        {
          'id': 'pe1',
          'sets': 4,
          'reps_min': 8,
          'reps_max': 10,
          'rest_sec': 90,
          'order_index': 1,
          'exercises': exerciseJson,
        },
      ],
    });
    expect(d.exercises.map((e) => e.exercise.name), [
      'Düz Bench Press',
      'Yana Açış',
    ]);
    expect(d.exercises.first.setsRepsLabel, '4 set × 8-10 tekrar');
    expect(d.program.exerciseCount, 2);
    expect(d.program.displayImageUrl, 'assets/exercises/bench_press.jpg');
  });

  test('yakılan kalori: MET 5 × kilo × saat', () {
    expect(
      FitnessCalculator.workoutCalories(
        weightKg: 80,
        duration: const Duration(minutes: 45),
      ),
      300, // 5 × 80 × 0.75
    );
  });
}
