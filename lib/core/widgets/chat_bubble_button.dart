import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Sağ altta yüzen yuvarlak AI Koç baloncuğu (hafif "nefes alan" parıltı ile).
class ChatBubbleButton extends StatefulWidget {
  const ChatBubbleButton({super.key, required this.onPressed, this.size = 58});

  final VoidCallback onPressed;
  final double size;

  @override
  State<ChatBubbleButton> createState() => _ChatBubbleButtonState();
}

class _ChatBubbleButtonState extends State<ChatBubbleButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'AI Koç ile sohbet et',
      child: AnimatedBuilder(
        animation: _glow,
        builder: (context, child) => DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(
                  alpha: 0.25 + 0.2 * _glow.value,
                ),
                blurRadius: 14 + 10 * _glow.value,
                spreadRadius: 1,
              ),
            ],
          ),
          child: child,
        ),
        child: Material(
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: Ink(
            width: widget.size,
            height: widget.size,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primary, AppColors.primaryDark],
              ),
            ),
            child: InkWell(
              onTap: widget.onPressed,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(
                    Icons.chat_bubble_rounded,
                    color: AppColors.onPrimary,
                    size: 26,
                  ),
                  Positioned(
                    top: widget.size * 0.33,
                    child: const Text(
                      'AI',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        height: 1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
