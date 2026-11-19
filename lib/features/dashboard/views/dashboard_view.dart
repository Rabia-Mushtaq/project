import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../data/models/daily_plan_model.dart';
import '../../../routes/app_routes.dart';
import '../../analytics/widgets/productivity_trend_card.dart';
import '../../analytics/widgets/stress_trend_card.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../tasks/controllers/task_controller.dart';
import '../controllers/daily_plan_controller.dart';
import '../controllers/dashboard_controller.dart';
import '../views/daily_plan_sheet.dart';
import '../widgets/daily_plan_card.dart';
import '../widgets/daily_setup_cards.dart';
import '../widgets/dashboard_status_card.dart';

class DashboardView extends StatelessWidget {
  final void Function(int tabIndex)? onNavigateTab;
  final VoidCallback? onOpenDrawer;

  const DashboardView({super.key, this.onNavigateTab, this.onOpenDrawer});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final auth = context.watch<AuthController>();
    final dashboard = context.watch<DashboardController>();
    final dailyPlan = context.watch<DailyPlanController>();
    final user = auth.currentUser;
    final weeklyMetrics = _weeklyMetrics(dailyPlan.metrics);

    return Scaffold(
      appBar: AppBar(
        leading: onOpenDrawer != null
            ? IconButton(
                icon: const Icon(Icons.menu_rounded),
                tooltip: 'Open Menu',
                onPressed: onOpenDrawer,
              )
            : null,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundImage: user?.avatarUrl != null
                  ? NetworkImage(user!.avatarUrl)
                  : null,
              child: user?.avatarUrl == null ? const Icon(Icons.person) : null,
            ),
            const SizedBox(width: AppDimensions.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${AppStrings.greetingMorning} ${user?.userName.split(' ').first ?? 'Researcher'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(fontSize: 13),
                  ),
                  Text(
                    user?.role ?? 'BSCS Student Researcher',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.pushNamed(context, AppRoutes.settings),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: dashboard.refresh,
        child: SingleChildScrollView(
          padding: AppDimensions.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppDimensions.sm),
              // todays stress and productivity card
              DashboardStatusCard(
                stressLabel: dailyPlan.displayStressLabel,
                aiConfidence: dailyPlan.displayStressConfidence,
                productivityLabel: dashboard.hasProductivityData
                    ? dashboard.productivityLabel
                    : '---',
                productivityScore: dashboard.hasProductivityData
                    ? '${dashboard.productivityScore.toStringAsFixed(1)}/100'
                    : '---',
                onViewAnalytics: () {
                  if (onNavigateTab != null) {
                    onNavigateTab!(3);
                  } else {
                    Navigator.pushNamed(context, AppRoutes.analytics);
                  }
                },
              ),
              const SizedBox(height: AppDimensions.base),
              if (dailyPlan.setupComplete)
                DailyPlanCard(
                  dailyPlan: dailyPlan,
                  onEditPlan: () => _openDailyPlanSheet(context, dailyPlan),
                )
              else
                DailySetupCards(
                  dailyPlan: dailyPlan,
                  onOpenPlanSheet: () =>
                      _openDailyPlanSheet(context, dailyPlan),
                ),
              const SizedBox(height: AppDimensions.lg),
              Text(
                'Weekly History',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppDimensions.xs),
              Text(
                'Stress predictions and productivity scores from the last 7 days',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),
              const SizedBox(height: AppDimensions.sm),
              Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                    child: const Icon(
                      Icons.checklist_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                  title: const Text('Manage Your Tasks'),
                  subtitle: const Text('Open Task Manager to plan and track your work'),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                  onTap: () {
                    if (onNavigateTab != null) {
                      onNavigateTab!(2);
                    } else {
                      Navigator.pushNamed(context, AppRoutes.tasks);
                    }
                  },
                ),
              ),
              const SizedBox(height: AppDimensions.md),
              StressTrendCard(metrics: weeklyMetrics),
              const SizedBox(height: AppDimensions.md),
              ProductivityTrendCard(metrics: weeklyMetrics),
              const SizedBox(height: AppDimensions.xxl),
            ],
          ),
        ),
      ),
    );
  }

  List<DailyMetric> _weeklyMetrics(List<DailyMetric> metrics) {
    final cutoff = DateTime.now().subtract(const Duration(days: 6));
    final start = DateTime(cutoff.year, cutoff.month, cutoff.day);
    return metrics.where((metric) {
      final date = DateTime(
        metric.date.year,
        metric.date.month,
        metric.date.day,
      );
      return !date.isBefore(start);
    }).toList();
  }

  Future<void> _openDailyPlanSheet(
    BuildContext context,
    DailyPlanController dailyPlan,
  ) async {
    final taskController = context.read<TaskController>();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) =>
          DailyPlanSheet(dailyPlan: dailyPlan, taskController: taskController),
    );
  }
}
