import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../routes/app_routes.dart';
import '../../dashboard/controllers/daily_plan_controller.dart';
import '../../dashboard/controllers/dashboard_controller.dart';
import '../controllers/analytics_controller.dart';
import '../widgets/productivity_trend_card.dart';
import '../widgets/stress_trend_card.dart';
import '../widgets/yerkes_dodson_painter.dart';

class AnalyticsView extends StatelessWidget {
  final VoidCallback? onOpenDrawer;

  const AnalyticsView({super.key, this.onOpenDrawer});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final analytics = context.watch<AnalyticsController>();
    final dashboard = context.watch<DashboardController>();
    final dailyPlan = context.watch<DailyPlanController>();

    final curArousal = dashboard.yerkesArousal;
    final curPerf = dashboard.yerkesPerformance;

    return Scaffold(
      appBar: AppBar(
        leading: onOpenDrawer != null
            ? IconButton(
                icon: const Icon(Icons.menu_rounded),
                tooltip: 'Open navigation',
                onPressed: onOpenDrawer,
              )
            : null,
        title: const Text('Yerkes-Dodson Analytics'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded),
            onPressed: () => Navigator.pushNamed(context, AppRoutes.history),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppDimensions.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Inverted-U Cognitive Modeling',
                style: theme.textTheme.displayMedium,
              ),
              const SizedBox(height: AppDimensions.xs),
              Text(
                'Correlating biological arousal with task completion velocity.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppDimensions.lg),

              Text(
                'Stress and Productivity Trends',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppDimensions.sm),
              StressTrendCard(metrics: dailyPlan.metrics),
              const SizedBox(height: AppDimensions.md),
              ProductivityTrendCard(metrics: dailyPlan.metrics),
              const SizedBox(height: AppDimensions.lg),

              // Yerkes-Dodson Custom Painter Card
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Yerkes-Dodson Inverted-U Curve',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                        const SizedBox(width: AppDimensions.sm),
                        Flexible(child: StatusBadge(label: dashboard.cognitiveState)),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.md),
                    SizedBox(
                      height: 180,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: YerkesDodsonPainter(
                          currentArousal: curArousal,
                          currentPerformance: curPerf,
                          historyPoints: analytics.productivityLogs,
                          isDark: isDark,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Expanded(
                          child: _ZoneLabel(title: 'Under-Arousal', range: '0.0 - 0.35'),
                        ),
                        const Expanded(
                          child: _ZoneLabel(title: 'Flow State Apex', range: '0.35 - 0.65', isApex: true),
                        ),
                        const Expanded(
                          child: _ZoneLabel(title: 'Distress / Burnout', range: '0.65 - 1.0'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.lg),

              // Summary Coordinates Box
              Row(
                children: [
                  Expanded(
                    child: AppCard(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Arousal Coordinate (X)', style: theme.textTheme.bodySmall?.copyWith(fontSize: 11)),
                          const SizedBox(height: 4),
                          Text(
                            curArousal.toStringAsFixed(2),
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text('Autonomic Strain', style: theme.textTheme.bodySmall?.copyWith(fontSize: 10)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppDimensions.md),
                  Expanded(
                    child: AppCard(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Performance Coordinate (Y)', style: theme.textTheme.bodySmall?.copyWith(fontSize: 11)),
                          const SizedBox(height: 4),
                          Text(
                            '${(curPerf * 100).toInt()}%',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.flowState,
                            ),
                          ),
                          Text('Calculated Efficiency', style: theme.textTheme.bodySmall?.copyWith(fontSize: 10)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.lg),

              // Cognitive State Distribution
              Text('Cognitive State Distribution', style: theme.textTheme.titleMedium),
              const SizedBox(height: AppDimensions.sm),
              ...analytics.stateDistribution.entries.map((entry) {
                final percent = (entry.value * 100).toInt();
                Color barColor;
                if (entry.key.contains('Flow') || entry.key.contains('Optimal')) {
                  barColor = AppColors.flowState;
                } else if (entry.key.contains('Burnout')) {
                  barColor = AppColors.highStress;
                } else {
                  barColor = AppColors.underArousal;
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: AppDimensions.sm),
                  child: AppCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                entry.key,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(fontSize: 13),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text('$percent%', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: entry.value,
                            backgroundColor: barColor.withValues(alpha: 0.15),
                            valueColor: AlwaysStoppedAnimation<Color>(barColor),
                            minHeight: 6,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),

              const SizedBox(height: AppDimensions.lg),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, AppDimensions.buttonHeight),
                ),
                icon: const Icon(Icons.history_rounded),
                label: const Text('View Longitudinal History Timeline'),
                onPressed: () => Navigator.pushNamed(context, AppRoutes.history),
              ),
              const SizedBox(height: AppDimensions.xxl),
            ],
          ),
        ),
      ),
    );
  }
}

class _ZoneLabel extends StatelessWidget {
  final String title;
  final String range;
  final bool isApex;

  const _ZoneLabel({
    required this.title,
    required this.range,
    this.isApex = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: isApex ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: isApex ? TextAlign.center : TextAlign.start,
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 10,
            fontWeight: isApex ? FontWeight.w700 : FontWeight.w500,
            color: isApex ? AppColors.flowState : null,
          ),
        ),
        Text(
          range,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: isApex ? TextAlign.center : TextAlign.start,
          style: theme.textTheme.bodySmall?.copyWith(fontSize: 9),
        ),
      ],
    );
  }
}
