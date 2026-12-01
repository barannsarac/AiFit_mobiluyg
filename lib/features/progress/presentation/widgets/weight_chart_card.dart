import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../core/models/fitness_enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../application/progress_providers.dart';

/// "Kilo Grafiği" kartı: başlık, son kilo + dönem içindeki değişim ve
/// çizgi grafik.
class WeightChartCard extends StatelessWidget {
  const WeightChartCard({
    super.key,
    required this.data,
    required this.latestWeightKg,
    required this.goal,
    this.loading = false,
  });

  final WeightChartData? data;
  final double? latestWeightKg;
  final FitnessGoal? goal;
  final bool loading;

  /// Değişim hedefe doğru mu? Yağ yakmada azalma, kas kazanımında artma iyi.
  Color _changeColor(double change) {
    if (change.abs() < 0.05) return AppColors.textSecondary;
    return switch (goal) {
      FitnessGoal.fatLoss => change < 0 ? AppColors.primary : AppColors.calorie,
      FitnessGoal.muscleGain =>
        change > 0 ? AppColors.primary : AppColors.calorie,
      _ => AppColors.textSecondary,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final change = data?.change;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('Kilo Grafiği', style: theme.titleMedium)),
              if (latestWeightKg != null)
                Text(
                  '${Fmt.decimal(latestWeightKg!)} kg',
                  style: theme.titleMedium,
                ),
              if (change != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Text(
                  change.abs() < 0.05
                      ? '= 0 kg'
                      : '${change < 0 ? '↓' : '↑'} ${Fmt.decimal(change.abs())} kg',
                  style: theme.titleSmall?.copyWith(
                    color: _changeColor(change),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: 200,
            child: loading || data == null
                ? const Center(child: CircularProgressIndicator())
                : data!.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.monitor_weight_outlined,
                          color: AppColors.textMuted,
                          size: 36,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text('Henüz kilo kaydın yok', style: theme.bodyMedium),
                      ],
                    ),
                  )
                : _WeightLineChart(data: data!),
          ),
        ],
      ),
    );
  }
}

class _WeightLineChart extends StatelessWidget {
  const _WeightLineChart({required this.data});

  final WeightChartData data;

  static final _dayName = DateFormat('E', 'tr_TR'); // Pzt, Sal, Çar...
  static final _dayMonth = DateFormat('d MMM', 'tr_TR'); // 22 Kas
  static final _month = DateFormat('MMM', 'tr_TR'); // Oca, Şub...

  /// Y ekseni: verinin min–max değerine göre, biraz pay bırakarak.
  ({double min, double max, double interval}) _yScale() {
    final values = data.points.map((p) => p.weightKg);
    final lo = values.reduce(math.min);
    final hi = values.reduce(math.max);
    final pad = math.max(0.5, (hi - lo) * 0.2);
    final min = (lo - pad).floorToDouble();
    final max = (hi + pad).ceilToDouble();
    // Yaklaşık 4 aralık; 0,5'in katına yuvarla.
    final interval = math.max(0.5, (((max - min) / 4) * 2).roundToDouble() / 2);
    return (min: min, max: max, interval: interval);
  }

  /// Hangi x değerlerinde alt etiket gösterilir.
  bool _showBottomLabel(int i) => switch (data.period) {
    ProgressPeriod.week => true,
    ProgressPeriod.month => i % 7 == 1 || i == data.period.buckets - 1,
    // Son ay dahil her iki ayda bir (kalabalık olmasın).
    ProgressPeriod.year => (data.period.buckets - 1 - i) % 2 == 0,
  };

  String _bottomLabel(int i) {
    final date = data.dateAt(i);
    return switch (data.period) {
      ProgressPeriod.week => _dayName.format(date),
      ProgressPeriod.month => _dayMonth.format(date),
      ProgressPeriod.year => _month.format(date),
    };
  }

  @override
  Widget build(BuildContext context) {
    final y = _yScale();
    final labelStyle = Theme.of(context).textTheme.labelSmall
        ?.copyWith(color: AppColors.textSecondary);

    final bar = LineChartBarData(
      spots: [
        for (final p in data.points) FlSpot(p.index.toDouble(), p.weightKg),
      ],
      isCurved: data.points.length > 2,
      preventCurveOverShooting: true,
      color: AppColors.primary,
      barWidth: 3,
      isStrokeCapRound: true,
      dotData: FlDotData(
        show: true,
        getDotPainter: (spot, _, _, _) => FlDotCirclePainter(
          radius: 4,
          color: AppColors.primary,
          strokeWidth: 2,
          strokeColor: AppColors.surface,
        ),
      ),
      belowBarData: BarAreaData(
        show: true,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.primary.withValues(alpha: 0.35),
            AppColors.primary.withValues(alpha: 0.0),
          ],
        ),
      ),
    );

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (data.period.buckets - 1).toDouble(),
        minY: y.min,
        maxY: y.max,
        lineBarsData: [bar],
        // Son noktada değer etiketi.
        showingTooltipIndicators: [
          ShowingTooltipIndicators([LineBarSpot(bar, 0, bar.spots.last)]),
        ],
        lineTouchData: LineTouchData(
          enabled: false,
          handleBuiltInTouches: false,
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => AppColors.surfaceLight,
            tooltipBorder: const BorderSide(color: AppColors.primary),
            tooltipBorderRadius: BorderRadius.circular(AppRadius.sm),
            tooltipPadding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 4,
            ),
            tooltipMargin: 10,
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipItems: (spots) => [
              for (final s in spots)
                LineTooltipItem(
                  '${Fmt.decimal(s.y)} kg',
                  const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
        ),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: y.interval,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: AppColors.border, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              interval: y.interval,
              getTitlesWidget: (value, meta) {
                // Kenardaki (min/max) etiketleri gizle; kalabalık olmasın.
                if (value == meta.min || value == meta.max) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  meta: meta,
                  child: Text(Fmt.decimal(value), style: labelStyle),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 26,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final i = value.round();
                if (value != i.toDouble() || !_showBottomLabel(i)) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  meta: meta,
                  // Kenardaki etiketler kartın dışına taşmasın.
                  fitInside: SideTitleFitInsideData.fromTitleMeta(meta),
                  child: Text(_bottomLabel(i), style: labelStyle),
                );
              },
            ),
          ),
        ),
      ),
      duration: const Duration(milliseconds: 300),
    );
  }
}
