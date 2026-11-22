import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../routes/app_routes.dart';
import '../../dashboard/controllers/daily_plan_controller.dart';
import '../widgets/productivity_trend_card.dart';
import '../widgets/stress_trend_card.dart';

class AnalyticsView extends StatelessWidget {
  final VoidCallback? onOpenDrawer;

  const AnalyticsView({super.key, this.onOpenDrawer});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dailyPlan = context.watch<DailyPlanController>();
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month);
    final monthlyMetrics = dailyPlan.metrics.where((metric) {
      return !metric.date.isBefore(monthStart) && !metric.date.isAfter(now);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        leading: onOpenDrawer != null
            ? IconButton(
                icon: const Icon(Icons.menu_rounded),
                tooltip: 'Open navigation',
                onPressed: onOpenDrawer,
              )
            : null,
        title: const Text('Analytics'),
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
                'Stress and Productivity Graphs',
                style: theme.textTheme.displayMedium,
              ),
              const SizedBox(height: AppDimensions.xs),
              Text(
                'Review daily stress predictions and productivity scores.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppDimensions.lg),
              StressTrendCard(metrics: dailyPlan.metrics),
              const SizedBox(height: AppDimensions.md),
              ProductivityTrendCard(metrics: dailyPlan.metrics),
              const SizedBox(height: AppDimensions.lg),
              Text(
                'Monthly Graphs',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppDimensions.xs),
              Text(
                'Day-by-day records for the current month',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: AppDimensions.sm),
              StressTrendCard(
                metrics: monthlyMetrics,
                maxPoints: 31,
                title: 'Monthly Stress Graph',
                subtitle: 'AI stress labels recorded each day this month',
                emptyMessage: 'No AI stress checks recorded this month yet.',
              ),
              const SizedBox(height: AppDimensions.md),
              ProductivityTrendCard(
                metrics: monthlyMetrics,
                maxPoints: 31,
                title: 'Monthly Productivity Graph',
                subtitle: 'Daily productivity scores recorded this month',
                emptyMessage: 'No productivity scores recorded this month yet.',
              ),
              const SizedBox(height: AppDimensions.lg),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(
                    double.infinity,
                    AppDimensions.buttonHeight,
                  ),
                ),
                icon: const Icon(Icons.history_rounded),
                label: const Text('View Longitudinal History Timeline'),
                onPressed: () =>
                    Navigator.pushNamed(context, AppRoutes.history),
              ),
              const SizedBox(height: AppDimensions.xxl),
            ],
          ),
        ),
      ),
    );
  }
}
