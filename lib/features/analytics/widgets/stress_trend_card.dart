import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/app_card.dart';
import '../../../data/models/daily_plan_model.dart';
import 'empty_chart_placeholder.dart';
import 'metric_trend_painter.dart';

class StressTrendCard extends StatelessWidget {
  final List<DailyMetric> metrics;
  final int maxPoints;
  final String title;
  final String subtitle;
  final String emptyMessage;

  const StressTrendCard({
    super.key,
    required this.metrics,
    this.maxPoints = 7,
    this.title = 'Stress Graph',
    this.subtitle = 'AI stress level across recent checks',
    this.emptyMessage = 'No AI stress checks recorded yet. Complete a voice assessment to start the trend.',
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final points = metrics
        .where((metric) => metric.stressValue != null)
        .toList();
    final limit = maxPoints < 1 ? 1 : maxPoints;
    final recent = points.length > limit
        ? points.sublist(points.length - limit)
        : points;
    final latest = recent.isEmpty ? null : recent.last;
    final accent = _colorForLabel(latest?.stressLabel);
    final gridColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.xs),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.monitor_heart_outlined, color: accent, size: 22),
            ],
          ),
          const SizedBox(height: AppDimensions.base),
          if (recent.isEmpty)
            EmptyChartPlaceholder(
              message: emptyMessage,
              icon: Icons.graphic_eq_outlined,
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppDimensions.sm,
                  runSpacing: AppDimensions.xs,
                  children: [
                    _LegendChip(
                      label: latest?.stressLabel ?? '---',
                      color: accent,
                    ),
                    _LegendChip(
                      label: latest?.stressConfidence == null
                          ? 'Confidence ---'
                          : 'Confidence ${latest!.stressConfidence!.toStringAsFixed(1)}%',
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.sm),
                SizedBox(
                  height: 132,
                  width: double.infinity,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildYAxisLabels(theme, isDark),
                      const SizedBox(width: AppDimensions.xs),
                      Expanded(
                        child: CustomPaint(
                          painter: MetricTrendPainter(
                            values: recent
                                .map((metric) => metric.stressValue)
                                .toList(),
                            color: accent,
                            gridColor: gridColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.xs),
                Padding(
                  padding: const EdgeInsets.only(left: 44),
                  child: _buildDateLabels(theme, recent, isDark),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildYAxisLabels(ThemeData theme, bool isDark) {
    final style = theme.textTheme.labelSmall?.copyWith(
      fontSize: 9,
      color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
    );
    return SizedBox(
      width: 40,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text('High', style: style),
          Text('Medium', style: style),
          Text('Low', style: style),
        ],
      ),
    );
  }

  Widget _buildDateLabels(
    ThemeData theme,
    List<DailyMetric> metrics,
    bool isDark,
  ) {
    final style = theme.textTheme.labelSmall?.copyWith(
      fontSize: 9,
      color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
    );
    if (metrics.length <= 7) {
      return Row(
        children: metrics.map((metric) {
          return Expanded(
            child: Text(
              DateFormat('E').format(metric.date),
              textAlign: TextAlign.center,
              style: style,
            ),
          );
        }).toList(),
      );
    }

    final indexes = <int>{0, metrics.length ~/ 2, metrics.length - 1}.toList()
      ..sort();
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: indexes.map((index) {
        return Text(
          DateFormat('E').format(metrics[index].date),
          style: style,
        );
      }).toList(),
    );
  }

  Color _colorForLabel(String? label) {
    final value = label?.toLowerCase().trim();
    if (value == null || value.isEmpty) return AppColors.primary;
    if (value.contains('low')) return AppColors.lowStress;
    if (value.contains('high') || value.contains('burnout')) {
      return AppColors.highStress;
    }
    return AppColors.moderateStress;
  }
}

class _LegendChip extends StatelessWidget {
  final String label;
  final Color color;

  const _LegendChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.sm,
        vertical: AppDimensions.xs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}
