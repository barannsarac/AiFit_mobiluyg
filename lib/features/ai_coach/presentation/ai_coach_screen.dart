import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/widgets/widgets.dart';
import '../../profile/data/profile_repository.dart';
import '../application/ai_coach_controller.dart';
import 'widgets/chat_widgets.dart';

class AiCoachScreen extends ConsumerStatefulWidget {
  const AiCoachScreen({super.key});

  static const suggestions = [
    'Göğüs için en iyi hareketler neler?',
    'Günde ne kadar protein almalıyım?',
    'Kas ağrısı için ne yapmalıyım?',
    'Antrenman öncesi ne yemeliyim?',
  ];

  @override
  ConsumerState<AiCoachScreen> createState() => _AiCoachScreenState();
}

class _AiCoachScreenState extends ConsumerState<AiCoachScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  AiCoachController get _controller =>
      ref.read(aiCoachControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    _input.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Liste ters çevrili olduğu için "en alt" = 0.
  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _input.text).trim();
    final state = ref.read(aiCoachControllerProvider).value;
    if (text.isEmpty || state == null || state.sending) return;
    _input.clear();
    await _controller.send(text);
  }

  Future<void> _confirmClear() async {
    final ok = await showConfirmDialog(
      context,
      icon: Icons.delete_sweep_outlined,
      destructive: true,
      title: 'Sohbeti temizle',
      message: 'Tüm sohbet geçmişin silinecek. Bu işlem geri alınamaz.',
      confirmLabel: 'Temizle',
    );
    if (!ok) return;
    try {
      await _controller.clearHistory();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Temizlenemedi: ${friendlyErrorMessage(e)}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final chat = ref.watch(aiCoachControllerProvider);
    final firstName =
        ref.watch(currentProfileProvider).value?.firstName ?? 'Sporcu';

    // Yeni mesaj, "yazıyor" ya da hata geldiğinde en alta kay.
    ref.listen(aiCoachControllerProvider, (prev, next) {
      final a = prev?.value;
      final b = next.value;
      if (b == null) return;
      if (a == null ||
          a.messages.length != b.messages.length ||
          a.sending != b.sending ||
          a.error != b.error) {
        _scrollToBottom();
      }
    });

    final s = chat.value;
    final hasMessages = s != null && s.messages.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(AppRoutes.home),
        ),
        centerTitle: false,
        titleSpacing: 0,
        title: const _CoachTitle(),
        actions: [
          IconButton(
            tooltip: 'Sohbeti temizle',
            onPressed: hasMessages && !(s.sending) ? _confirmClear : null,
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: chat.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Center(
                    child: ErrorRetry(
                      error: e,
                      title: 'Sohbet yüklenemedi',
                      onRetry: () => ref.invalidate(aiCoachControllerProvider),
                    ),
                  ),
                ),
                data: (s) => s.messages.isEmpty && !s.sending && s.error == null
                    ? _EmptyChat(
                        firstName: firstName,
                        onSuggestion: (q) => _send(q),
                      )
                    : _MessageList(
                        state: s,
                        controller: _scroll,
                        onRetry: _controller.retry,
                      ),
              ),
            ),
            _InputBar(
              controller: _input,
              enabled: s != null,
              sending: s?.sending ?? false,
              onSend: () => _send(),
            ),
          ],
        ),
      ),
    );
  }
}

class _CoachTitle extends StatelessWidget {
  const _CoachTitle();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Row(
      children: [
        const AiAvatar(size: 38),
        const SizedBox(width: AppSpacing.md),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('AI Koç', style: theme.titleMedium),
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'Çevrimiçi',
                  style: theme.bodySmall?.copyWith(color: AppColors.primary),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _MessageList extends StatelessWidget {
  const _MessageList({
    required this.state,
    required this.controller,
    required this.onRetry,
  });

  final AiCoachState state;
  final ScrollController controller;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    // Ters liste: 0. öğe en altta (en yeni).
    final items = <Widget>[
      if (state.error != null)
        ChatErrorBubble(message: state.error!, onRetry: onRetry),
      if (state.sending) const TypingIndicator(),
      for (final m in state.messages.reversed)
        ChatBubble(key: ValueKey(m.id), message: m),
    ];
    return ListView.builder(
      controller: controller,
      reverse: true,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      itemCount: items.length,
      itemBuilder: (_, i) => items[i],
    );
  }
}

class _EmptyChat extends StatelessWidget {
  const _EmptyChat({required this.firstName, required this.onSuggestion});

  final String firstName;
  final ValueChanged<String> onSuggestion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      children: [
        const SizedBox(height: AppSpacing.xxl),
        const Center(child: AiAvatar(size: 96)),
        const SizedBox(height: AppSpacing.xl),
        Text(
          'Merhaba $firstName! 💪 Ben senin kişisel antrenörünüm. '
          'Antrenman, beslenme ya da vücut geliştirme hakkında ne sormak '
          'istersin?',
          style: theme.titleMedium?.copyWith(height: 1.4),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xl),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final q in AiCoachScreen.suggestions)
              _SuggestionChip(label: q, onTap: () => onSuggestion(q)),
          ],
        ),
      ],
    );
  }
}

class _SuggestionChip extends StatelessWidget {
  const _SuggestionChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.pill);
    return Material(
      color: AppColors.surfaceLight,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }
}

/// Mesaj kutusu + yeşil gönder butonu. Boşken ya da gönderirken pasif.
class _InputBar extends StatelessWidget {
  const _InputBar({
    required this.controller,
    required this.enabled,
    required this.sending,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool enabled;
  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final canSend = enabled && !sending && controller.text.trim().isNotEmpty;
    final nearLimit =
        controller.text.length > AiCoachController.maxLength - 100;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      decoration: const BoxDecoration(
        color: AppColors.navBar,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              enabled: enabled,
              minLines: 1,
              maxLines: 4,
              maxLength: AiCoachController.maxLength,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => canSend ? onSend() : null,
              cursorColor: AppColors.primary,
              decoration: InputDecoration(
                hintText: 'AI Koç\'a bir şey sor...',
                // Sayaç yalnızca sınıra yaklaşınca görünür.
                counterText: nearLimit ? null : '',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  borderSide: const BorderSide(color: AppColors.primary),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Padding(
            padding: EdgeInsets.only(bottom: nearLimit ? 22 : 2),
            child: SizedBox.square(
              dimension: 50,
              child: IconButton.filled(
                tooltip: 'Gönder',
                onPressed: canSend ? onSend : null,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  disabledBackgroundColor: AppColors.surfaceLight,
                  disabledForegroundColor: AppColors.textMuted,
                ),
                icon: sending
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.textMuted,
                        ),
                      )
                    : const Icon(Icons.send_rounded),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
