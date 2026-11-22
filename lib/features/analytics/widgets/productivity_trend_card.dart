import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/app_card.dart';
import '../../../data/models/daily_plan_model.dart';
import 'empty_chart_placeholder.dart';
import 'metric_trend_painter.dart';

class ProductivityTrendCard extends StatelessWidget {
  final List<DailyMetric> metrics;

  const ProductivityTrendCard({super.key, required this.metrics});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final points = metrics
        .where((metric) => metric.productivityScore != null)
        .toList();
    final recent = points.length > 7 ? points.sublist(points.length - 7) : points;
    final latest = recent.isEmpty ? null : recent.last;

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
                      'Productivity Trend',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.xs),
                    Text(
                      'Daily productivity score from completed work and time used',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.trending_up, color: AppColors.primary, size: 22),
            ],
          ),
          const SizedBox(height: AppDimensions.base),
          if (recent.isEmpty)
            const EmptyChartPlaceholder(
              message: 'No productivity score recorded yet. Add and complete tasks to start the trend.',
              icon: Icons.bar_chart_outlined,
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppDimensions.sm,
                  runSpacing: AppDimensions.xs,
                  children: [
                    _ScoreChip(
                      label: latest?.productivityScore == null
                          ? 'Score ---'
                          : 'Score ${latest!.productivityScore!.toStringAsFixed(1)}/100',
                    ),
                    _LegendChip(label: latest?.productivityLabel ?? '---'),
                  ],
                ),
                const SizedBox(height: AppDimensions.sm),
                SizedBox(
                  height: 132,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: MetricTrendPainter(
                      values: recent
                          .map((metric) => metric.productivityScore)
                          .toList(),
                      color: AppColors.primary,
                      gridColor: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.xs),
                Row(
                  children: recent.map((metric) {
                    return Expanded(
                      child: Text(
                        DateFormat('MM/dd').format(metric.date),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 9,
                          color: isDark
                              ? AppColors.darkTextMuted
                              : AppColors.lightTextMuted,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppDimensions.xs),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('0', style: theme.textTheme.labelSmall),
                    Text('50', style: theme.textTheme.labelSmall),
                    Text('100', style: theme.textTheme.labelSmall),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _ScoreChip extends StatelessWidget {
  final String label;

  const _ScoreChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.sm,
        vertical: AppDimensions.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _LegendChip extends StatelessWidget {
  final String label;

  const _LegendChip({required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.sm,
        vertical: AppDimensions.xs,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
