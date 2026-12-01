import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../data/ai_coach_repository.dart';
import '../data/models/chat_message.dart';

class AiCoachState {
  const AiCoachState({
    this.messages = const [],
    this.sending = false,
    this.error,
    this.failedText,
  });

  final List<ChatMessage> messages;

  /// Cevap bekleniyor ("yazıyor..." gösterilir, gönderim kilitli).
  final bool sending;

  /// Son gönderimin hatası (uyarı baloncuğu).
  final String? error;

  /// Hata alan mesaj ("Tekrar dene" bununla yeniden gönderir).
  final String? failedText;

  AiCoachState copyWith({
    List<ChatMessage>? messages,
    bool? sending,
    String? error,
    String? failedText,
    bool clearError = false,
  }) {
    return AiCoachState(
      messages: messages ?? this.messages,
      sending: sending ?? this.sending,
      error: clearError ? null : (error ?? this.error),
      failedText: clearError ? null : (failedText ?? this.failedText),
    );
  }
}

final aiCoachControllerProvider =
    AsyncNotifierProvider.autoDispose<AiCoachController, AiCoachState>(
      AiCoachController.new,
    );

class AiCoachController extends AsyncNotifier<AiCoachState> {
  static const maxLength = 1000;

  AiCoachRepository get _repo => ref.read(aiCoachRepositoryProvider);

  @override
  Future<AiCoachState> build() async {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) throw const NotSignedInException();
    final history = await ref
        .watch(aiCoachRepositoryProvider)
        .fetchHistory(userId);
    return AiCoachState(messages: history);
  }

  AiCoachState get _s => state.requireValue;

  void _emit(AiCoachState s) {
    if (ref.mounted) state = AsyncData(s);
  }

  /// Mesajı gönderir. Kullanıcı mesajı hemen ekranda görünür (iyimser);
  /// cevap gelince sunucudaki kayıtlarla değiştirilir.
  Future<void> send(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || !state.hasValue || _s.sending) return;

    final local = ChatMessage(
      id: 'local-${DateTime.now().microsecondsSinceEpoch}',
      role: ChatRole.user,
      content: text.length > maxLength ? text.substring(0, maxLength) : text,
      createdAt: DateTime.now(),
      isLocal: true,
    );
    _emit(
      _s.copyWith(
        messages: [..._s.messages, local],
        sending: true,
        clearError: true,
      ),
    );

    try {
      final result = await _repo.sendMessage(local.content);
      _emit(
        _s.copyWith(
          messages: [
            for (final m in _s.messages)
              if (m.id != local.id) m,
            result.user,
            result.reply,
          ],
          sending: false,
        ),
      );
    } on AiCoachException catch (e) {
      // İyimser mesaj kalır; altında uyarı ve "Tekrar dene" gösterilir.
      _emit(
        _s.copyWith(
          sending: false,
          error: e.message,
          failedText: local.content,
        ),
      );
    }
  }

  /// Hata alan mesajı (ekrandaki kopyasını kaldırıp) yeniden gönderir.
  Future<void> retry() async {
    final text = _s.failedText;
    if (text == null) return;
    final lastLocal = _s.messages.lastWhere(
      (m) => m.isLocal && m.content == text,
      orElse: () => _s.messages.last,
    );
    _emit(
      _s.copyWith(
        messages: [
          for (final m in _s.messages)
            if (m.id != lastLocal.id || !m.isLocal) m,
        ],
        clearError: true,
      ),
    );
    await send(text);
  }

  Future<void> clearHistory() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) throw const NotSignedInException();
    await _repo.clearHistory(userId);
    _emit(const AiCoachState());
  }
}
