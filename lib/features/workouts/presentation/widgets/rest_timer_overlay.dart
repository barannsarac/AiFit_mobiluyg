import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import 'elapsed_clock.dart';

/// Dinlenme sayacı: büyük geri sayım, "+15 sn" ve "Atla".
/// Kalan süre [endsAt] anına göre hesaplanır; uygulama arka plana gidip
/// gelse de doğru kalır. Süre bitince titreşir ve [onFinished] çağrılır.
class RestTimerOverlay extends StatefulWidget {
  const RestTimerOverlay({
    super.key,
    required this.endsAt,
    required this.totalSec,
    required this.nextLabel,
    required this.onAddTime,
    required this.onSkip,
    required this.onFinished,
  });

  final DateTime endsAt;
  final int totalSec;

  /// Ör. "Sıradaki: 2. Set"
  final String nextLabel;
  final VoidCallback onAddTime;
  final VoidCallback onSkip;
  final VoidCallback onFinished;

  @override
  State<RestTimerOverlay> createState() => _RestTimerOverlayState();
}

class _RestTimerOverlayState extends State<RestTimerOverlay> {
  Timer? _timer;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
  }

  @override
  void didUpdateWidget(RestTimerOverlay old) {
    super.didUpdateWidget(old);
    if (old.endsAt != widget.endsAt) _finished = false;
  }

  Duration get _remaining {
    final r = widget.endsAt.difference(DateTime.now());
    return r.isNegative ? Duration.zero : r;
  }

  Future<void> _tick() async {
    if (!mounted) return;
    setState(() {});
    if (_finished || _remaining > Duration.zero) return;
    _finished = true;
    // Süre bitti: üç kısa titreşim.
    for (var i = 0; i < 3; i++) {
      await HapticFeedback.vibrate();
      await Future<void>.delayed(const Duration(milliseconds: 220));
    }
    if (mounted) widget.onFinished();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final remaining = _remaining;
    // Yuvarlama: 59.6 sn "01:00" görünsün.
    final shown = Duration(seconds: (remaining.inMilliseconds / 1000).ceil());
    final progress = widget.totalSec <= 0
        ? 0.0
        : remaining.inMilliseconds / (widget.totalSec * 1000);

    return ColoredBox(
      color: AppColors.backgroundDeep.withValues(alpha: 0.97),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            children: [
              const Spacer(),
              Text('Dinlenme', style: theme.headlineSmall),
              const SizedBox(height: AppSpacing.xs),
              Text(widget.nextLabel, style: theme.bodyMedium),
              const SizedBox(height: AppSpacing.xxl),
              CircularProgressRing(
                progress: progress,
                size: 230,
                lineWidth: 12,
                animate: false,
                center: Text(
                  formatDuration(shown),
                  style: theme.headlineLarge?.copyWith(
                    fontSize: 56,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: AppOutlineButton(
                      label: '+15 sn',
                      icon: Icons.add_rounded,
                      onPressed: widget.onAddTime,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: PrimaryButton(
                      label: 'Atla',
                      icon: Icons.skip_next_rounded,
                      onPressed: widget.onSkip,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
