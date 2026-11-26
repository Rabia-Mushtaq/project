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
  final List<DateTime>? dates;
  final bool useDayNumbers;
  final String title;
  final String subtitle;
  final String emptyMessage;

  const StressTrendCard({
    super.key,
    required this.metrics,
    this.dates,
    this.useDayNumbers = false,
    this.title = 'Stress Graph',
    this.subtitle = 'AI stress level across recent checks',
    this.emptyMessage = 'No AI stress checks recorded yet. Complete a voice assessment to start the trend.',
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final displayDates = dates ??
        metrics
            .map((metric) => DateTime(
                  metric.date.year,
                  metric.date.month,
                  metric.date.day,
                ))
            .toList();
    final byDate = <String, DailyMetric>{
      for (final metric in metrics) _dateKey(metric.date): metric,
    };
    final slots = displayDates.map((date) => byDate[_dateKey(date)]).toList();
    final values = slots.map((metric) => metric?.stressValue).toList();
    final available = slots.whereType<DailyMetric>().toList();
    final latest = available.isEmpty ? null : available.last;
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
          if (available.isEmpty)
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
                            values: values,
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
                  child: _buildDateLabels(
                    theme,
                    displayDates,
                    isDark,
                    useDayNumbers,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  String _dateKey(DateTime date) =>
      DateFormat('yyyy-MM-dd').format(DateTime(date.year, date.month, date.day));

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
    List<DateTime> dates,
    bool isDark,
    bool showDayNumbers,
  ) {
    final style = theme.textTheme.labelSmall?.copyWith(
      fontSize: 9,
      color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
    );
    if (dates.isEmpty) return const SizedBox.shrink();

    if (showDayNumbers) {
      final indexes = <int>{0, dates.length ~/ 2, dates.length - 1}.toList()
        ..sort();
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: indexes.map((index) {
          return Text(
            DateFormat('d').format(dates[index]),
            style: style,
          );
        }).toList(),
      );
    }

    if (dates.length <= 7) {
      return Row(
        children: dates.map((date) {
          return Expanded(
            child: Text(
              DateFormat('E').format(date),
              textAlign: TextAlign.center,
              style: style,
            ),
          );
        }).toList(),
      );
    }

    final indexes = <int>{0, dates.length ~/ 2, dates.length - 1}.toList()
      ..sort();
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: indexes.map((index) {
        return Text(
          DateFormat('E').format(dates[index]),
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
