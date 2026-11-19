import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/metric_card.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../routes/app_routes.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../tasks/controllers/task_controller.dart';
import '../controllers/daily_plan_controller.dart';
import '../controllers/dashboard_controller.dart';
import '../views/daily_plan_sheet.dart';
import '../widgets/cognitive_status_card.dart';
import '../widgets/daily_plan_card.dart';
import '../widgets/daily_setup_cards.dart';
import '../widgets/dashboard_status_card.dart';
import '../widgets/mini_yerkes_widget.dart';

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
              backgroundImage: user?.avatarUrl != null ? NetworkImage(user!.avatarUrl) : null,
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
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh Dashboard',
            onPressed: () => dashboard.refresh(),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.pushNamed(context, AppRoutes.settings),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => await dashboard.refresh(),
        child: SingleChildScrollView(
          padding: AppDimensions.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Backend Connection Indicator
              Align(
                alignment: Alignment.centerRight,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: dashboard.backendConnected
                        ? AppColors.flowState.withValues(alpha: 0.15)
                        : Colors.grey.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: dashboard.backendConnected ? AppColors.flowState : Colors.grey,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: dashboard.backendConnected ? AppColors.flowState : Colors.grey,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        dashboard.backendConnected ? 'Backend Live' : 'Local Mock',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: dashboard.backendConnected ? AppColors.flowState : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.sm),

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
                  onOpenPlanSheet: () => _openDailyPlanSheet(context, dailyPlan),
                ),
              const SizedBox(height: AppDimensions.lg),

              // Hero Cognitive Status Card
              CognitiveStatusCard(
                cognitiveState: dashboard.cognitiveState,
                stressLabel: dashboard.currentStressLabel,
                velocityScore: dashboard.currentVelocity,
                onCheckNow: () {
                  if (onNavigateTab != null) {
                    onNavigateTab!(1); // Go to Voice Lab
                  } else {
                    Navigator.pushNamed(context, AppRoutes.stressAssessmentHub);
                  }
                },
              ),
              const SizedBox(height: AppDimensions.lg),

              // --- FEATURE 6: PRODUCTIVITY & TASK METRICS DASHBOARD CARD ---
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.analytics_rounded, color: AppColors.primary, size: 20),
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Text(
                                  'Productivity & Task Metrics',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            if (onNavigateTab != null) onNavigateTab!(2);
                          },
                          child: const Text('All Tasks', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.md),

                    // Daily Productivity Score (difficulty-adjusted completion + time efficiency)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primary.withValues(alpha: 0.12),
                            AppColors.secondary.withValues(alpha: 0.07),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Daily Productivity Score',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: dashboard.hasProductivityData
                                          ? Row(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment: CrossAxisAlignment.end,
                                              children: [
                                                Text(
                                                  dashboard.productivityScore.toStringAsFixed(1),
                                                  style: theme.textTheme.headlineMedium?.copyWith(
                                                    fontWeight: FontWeight.w800,
                                                    color: AppColors.primary,
                                                    height: 1,
                                                  ),
                                                ),
                                                Padding(
                                                  padding: const EdgeInsets.only(left: 4, bottom: 3),
                                                  child: Text('/ 100', style: theme.textTheme.bodySmall),
                                                ),
                                              ],
                                            )
                                          : Text(
                                              '---',
                                              style: theme.textTheme.headlineMedium?.copyWith(
                                                fontWeight: FontWeight.w800,
                                                color: isDark
                                                    ? AppColors.darkTextMuted
                                                    : AppColors.lightTextMuted,
                                                height: 1,
                                              ),
                                            ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  StatusBadge(
                                    label: dashboard.hasProductivityData
                                        ? dashboard.productivityLabel
                                        : '---',
                                    color: dashboard.productivityLabel.toLowerCase().contains('optimal')
                                        ? AppColors.flowState
                                        : AppColors.moderateStress,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${dashboard.dailyCompletedTasks}/${dashboard.dailyTotalTasks} today',
                                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _buildEfficiencyItem(
                                  context,
                                  label: 'Completion (C_d)',
                                  value: dashboard.completionComponent,
                                  icon: Icons.task_alt_rounded,
                                  color: AppColors.flowState,
                                ),
                              ),
                              const SizedBox(width: AppDimensions.md),
                              Expanded(
                                child: _buildEfficiencyItem(
                                  context,
                                  label: 'Time Efficiency (V_d)',
                                  value: dashboard.timeEfficiency,
                                  icon: Icons.timer_outlined,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppDimensions.md),

                    // 3-Column Task Stats Row (Total, Completed, Pending)
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatItem(
                            context,
                            title: 'Total Tasks',
                            count: dashboard.totalTasks.toString(),
                            icon: Icons.list_alt_rounded,
                            color: AppColors.primary,
                          ),
                        ),
                        Container(width: 1, height: 40, color: theme.dividerColor),
                        Expanded(
                          child: _buildStatItem(
                            context,
                            title: 'Completed',
                            count: dashboard.completedTasks.toString(),
                            icon: Icons.check_circle_rounded,
                            color: AppColors.flowState,
                          ),
                        ),
                        Container(width: 1, height: 40, color: theme.dividerColor),
                        Expanded(
                          child: _buildStatItem(
                            context,
                            title: 'Pending',
                            count: dashboard.pendingTasks.toString(),
                            icon: Icons.pending_actions_rounded,
                            color: AppColors.warning,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.md),

                    // Task Completion Progress Bar
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                'Task Completion Rate',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${dashboard.completionPercentage.toStringAsFixed(1)}%',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.flowState,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: (dashboard.completionPercentage / 100.0).clamp(0.0, 1.0),
                            minHeight: 8,
                            backgroundColor: AppColors.flowState.withValues(alpha: 0.15),
                            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.flowState),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.lg),

              // 2x2 Metric Tiles Grid
              Row(
                children: [
                  Expanded(
                    child: MetricCard(
                      title: AppStrings.stressIndex,
                      value: '${dashboard.currentStressIndex.toInt()}/100',
                      subtitle: dashboard.currentStressLabel,
                      icon: Icons.monitor_heart_outlined,
                      iconColor: dashboard.currentStressLabel.toLowerCase().contains('high')
                          ? AppColors.highStress
                          : (dashboard.currentStressLabel.toLowerCase().contains('mod')
                              ? AppColors.moderateStress
                              : AppColors.lowStress),
                      onTap: () {
                        if (onNavigateTab != null) onNavigateTab!(1);
                      },
                    ),
                  ),
                  const SizedBox(width: AppDimensions.md),
                  Expanded(
                    child: MetricCard(
                      title: AppStrings.taskVelocity,
                      value: dashboard.currentVelocity.toStringAsFixed(1),
                      subtitle: 'tasks / hour',
                      icon: Icons.speed_rounded,
                      iconColor: AppColors.secondary,
                      onTap: () {
                        if (onNavigateTab != null) onNavigateTab!(2);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.md),
              Row(
                children: [
                  Expanded(
                    child: MetricCard(
                      title: AppStrings.focusMinutes,
                      value: '${dashboard.focusMinutesTotal}m',
                      subtitle: 'Active focus',
                      icon: Icons.timer_outlined,
                      iconColor: AppColors.primary,
                      onTap: () {
                        if (onNavigateTab != null) onNavigateTab!(2);
                      },
                    ),
                  ),
                  const SizedBox(width: AppDimensions.md),
                  Expanded(
                    child: MetricCard(
                      title: AppStrings.tasksDone,
                      value: '${dashboard.completedTasksCount}',
                      subtitle: 'Completed tasks',
                      icon: Icons.check_circle_outline,
                      iconColor: AppColors.flowState,
                      onTap: () {
                        if (onNavigateTab != null) onNavigateTab!(2);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.lg),

              // Active Alert Banner (If Present)
              if (dashboard.activeAlert != null) ...[
                AppCard(
                  color: isDark ? AppColors.darkCard : const Color(0xFFFEF3C7),
                  borderColor: AppColors.warning.withValues(alpha: 0.5),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.lightbulb_outline_rounded,
                          color: AppColors.warning,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: AppDimensions.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              dashboard.activeAlert!.title,
                              style: theme.textTheme.titleSmall?.copyWith(fontSize: 13),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              dashboard.activeAlert!.description,
                              style: theme.textTheme.bodySmall,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      TextButton(
                        onPressed: () {
                          Navigator.pushNamed(context, AppRoutes.breathingExercise);
                        },
                        child: const Text('Practice'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.lg),
              ],

              // Mini Yerkes-Dodson Curve Preview
              MiniYerkesWidget(
                currentArousal: dashboard.yerkesArousal,
                currentPerformance: dashboard.yerkesPerformance,
                onTap: () {
                  if (onNavigateTab != null) {
                    onNavigateTab!(3); // Analytics tab
                  } else {
                    Navigator.pushNamed(context, AppRoutes.analytics);
                  }
                },
              ),
              const SizedBox(height: AppDimensions.lg),

              // Recent Stress Assessments Carousel Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Recent Biometric Checks',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      if (onNavigateTab != null) onNavigateTab!(3);
                    },
                    child: const Text('View All'),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.sm),
              SizedBox(
                height: 125,
                child: dashboard.recentStress.isEmpty
                    ? Center(
                        child: Text(
                          'No stress checks yet today. Tap "Check Now" above.',
                          style: theme.textTheme.bodySmall,
                        ),
                      )
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: dashboard.recentStress.length,
                        separatorBuilder: (_, _) => const SizedBox(width: AppDimensions.md),
                        itemBuilder: (context, index) {
                          final item = dashboard.recentStress[index];
                          return SizedBox(
                            width: 230,
                            child: AppCard(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Flexible(
                                        child: StatusBadge(label: item.stressLabel),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        Formatters.formatTime(item.dateTime),
                                        style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    'Confidence: ${(item.confidenceScore * 100).toInt()}%',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          'Jitter: ${item.jitterVal}%',
                                          style: const TextStyle(fontSize: 10),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          'Shimmer: ${item.shimmerVal}%',
                                          style: const TextStyle(fontSize: 10),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: AppDimensions.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(
    BuildContext context, {
    required String title,
    required String count,
    required IconData icon,
    required Color color,
  }) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(
            count,
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          Text(
            title,
            style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildEfficiencyItem(
    BuildContext context, {
    required String label,
    required double value,
    required IconData icon,
    required Color color,
  }) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              '${value.toStringAsFixed(1)}%',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: (value / 100.0).clamp(0.0, 1.0),
            minHeight: 5,
            backgroundColor: color.withValues(alpha: 0.15),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  Future<void> _openDailyPlanSheet(
    BuildContext context,
    DailyPlanController dailyPlan,
  ) async {
    final taskController = context.read<TaskController>();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => DailyPlanSheet(
        dailyPlan: dailyPlan,
        taskController: taskController,
      ),
    );
  }
}
