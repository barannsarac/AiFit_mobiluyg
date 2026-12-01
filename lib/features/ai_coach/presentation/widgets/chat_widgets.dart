import 'package:material_ui/material_ui.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/chat_message.dart';

/// Yeşil yuvarlak AI Koç avatarı.
class AiAvatar extends StatelessWidget {
  const AiAvatar({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
      ),
      child: Icon(
        Icons.smart_toy_rounded,
        size: size * 0.58,
        color: AppColors.onPrimary,
      ),
    );
  }
}

final _time = DateFormat('HH:mm', 'tr_TR');

/// Sohbet baloncuğu: kullanıcı sağda (yeşil), AI solda (koyu kart, markdown).
class ChatBubble extends StatelessWidget {
  const ChatBubble({super.key, required this.message});

  final ChatMessage message;

  static const _radius = Radius.circular(AppRadius.lg);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final isUser = message.isUser;
    final maxWidth = MediaQuery.sizeOf(context).width * 0.78;

    final bubble = Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: isUser ? AppColors.primary : AppColors.surface,
        border: isUser ? null : Border.all(color: AppColors.border),
        borderRadius: BorderRadius.only(
          topLeft: _radius,
          topRight: _radius,
          bottomLeft: isUser ? _radius : const Radius.circular(4),
          bottomRight: isUser ? const Radius.circular(4) : _radius,
        ),
      ),
      child: isUser
          ? Text(
              message.content,
              style: theme.bodyLarge?.copyWith(color: AppColors.onPrimary),
            )
          : MarkdownBody(
              data: message.content,
              selectable: true,
              styleSheet: _markdownStyle(theme),
            ),
    );

    final time = Padding(
      padding: const EdgeInsets.only(top: 4, left: 4, right: 4),
      child: Text(
        message.isLocal ? 'Gönderiliyor…' : _time.format(message.createdAt),
        style: theme.labelSmall?.copyWith(color: AppColors.textMuted),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        mainAxisAlignment: isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            const AiAvatar(size: 30),
            const SizedBox(width: AppSpacing.sm),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: isUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [bubble, time],
            ),
          ),
        ],
      ),
    );
  }

  /// flutter_markdown kendi temasını bulamayabilir; tüm stiller açıkça verilir.
  static MarkdownStyleSheet _markdownStyle(TextTheme theme) {
    final body = (theme.bodyLarge ?? const TextStyle()).copyWith(
      color: AppColors.textPrimary,
      height: 1.45,
    );
    final heading = body.copyWith(fontWeight: FontWeight.w700);
    return MarkdownStyleSheet(
      p: body,
      strong: const TextStyle(fontWeight: FontWeight.w700),
      em: const TextStyle(fontStyle: FontStyle.italic),
      a: body.copyWith(
        color: AppColors.primary,
        decoration: TextDecoration.underline,
      ),
      h1: heading.copyWith(fontSize: 20),
      h2: heading.copyWith(fontSize: 18),
      h3: heading.copyWith(fontSize: 16),
      h4: heading,
      h5: heading,
      h6: heading,
      listBullet: body.copyWith(color: AppColors.primary),
      listIndent: 20,
      blockSpacing: 8,
      code: body.copyWith(
        fontFamily: 'monospace',
        fontSize: 13,
        backgroundColor: AppColors.surfaceLight,
      ),
      codeblockDecoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      blockquote: body.copyWith(color: AppColors.textSecondary),
      blockquoteDecoration: const BoxDecoration(
        border: Border(left: BorderSide(color: AppColors.primary, width: 3)),
      ),
      horizontalRuleDecoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      tableBody: body,
      tableHead: heading,
    );
  }
}

/// AI tarafında üç noktalı "yazıyor..." animasyonu.
class TypingIndicator extends StatefulWidget {
  const TypingIndicator({super.key});

  @override
  State<TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AiAvatar(size: 30),
          const SizedBox(width: AppSpacing.sm),
          Semantics(
            label: 'AI Koç yazıyor',
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md + 2,
              ),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border.all(color: AppColors.border),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(AppRadius.lg),
                  topRight: Radius.circular(AppRadius.lg),
                  bottomRight: Radius.circular(AppRadius.lg),
                  bottomLeft: Radius.circular(4),
                ),
              ),
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [for (var i = 0; i < 3; i++) _dot(i)],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dot(int i) {
    // Her nokta sırayla yukarı zıplar.
    final t = (_c.value - i * 0.18) % 1.0;
    final lift = t < 0.4 ? (t < 0.2 ? t / 0.2 : (0.4 - t) / 0.2) : 0.0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Transform.translate(
        offset: Offset(0, -5 * lift),
        child: Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: Color.lerp(AppColors.textMuted, AppColors.primary, lift),
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

/// Gönderim hatası: kırmızımsı uyarı baloncuğu + "Tekrar dene".
class ChatErrorBubble extends StatelessWidget {
  const ChatErrorBubble({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AiAvatar(size: 30),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * 0.78,
              ),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.12),
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.5),
                ),
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.error,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          message,
                          style: theme.bodyMedium?.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Tekrar dene'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
