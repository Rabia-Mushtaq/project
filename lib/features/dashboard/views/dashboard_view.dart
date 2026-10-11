import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/metric_card.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/models/task_model.dart';
import '../../../routes/app_routes.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../tasks/controllers/task_controller.dart';
import '../controllers/dashboard_controller.dart';
import '../widgets/cognitive_status_card.dart';
import '../widgets/mini_yerkes_widget.dart';

class DashboardView extends StatelessWidget {
  final void Function(int tabIndex)? onNavigateTab;

  const DashboardView({super.key, this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final auth = context.watch<AuthController>();
    final dashboard = context.watch<DashboardController>();
    final user = auth.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundImage: user?.avatarUrl != null ? NetworkImage(user!.avatarUrl) : null,
              child: user?.avatarUrl == null ? const Icon(Icons.person) : null,
            ),
            const SizedBox(width: AppDimensions.md),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${AppStrings.greetingMorning} ${user?.userName.split(' ').first ?? 'Researcher'}',
                  style: theme.textTheme.titleSmall?.copyWith(fontSize: 13),
                ),
                Text(
                  user?.role ?? 'BSCS Student Researcher',
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('All paralinguistic privacy buffers are active & protected.')),
              );
            },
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

              // 2x2 Metric Tiles Grid
              Row(
                children: [
                  Expanded(
                    child: MetricCard(
                      title: AppStrings.stressIndex,
                      value: '${dashboard.currentStressIndex.toInt()}/100',
                      subtitle: '${dashboard.currentStressLabel} Strain',
                      icon: Icons.monitor_heart_outlined,
                      iconColor: dashboard.currentStressLabel == 'High'
                          ? AppColors.highStress
                          : (dashboard.currentStressLabel == 'Moderate'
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
                      subtitle: 'Active today',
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
                      subtitle: 'Total finished',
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
                  Text(
                    'Recent Biometric Checks',
                    style: theme.textTheme.titleMedium,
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
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: dashboard.recentStress.length,
                  separatorBuilder: (_, _) => const SizedBox(width: AppDimensions.md),
                  itemBuilder: (context, index) {
                    final item = dashboard.recentStress[index];
                    return SizedBox(
                      width: 200,
                      child: AppCard(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                StatusBadge(label: item.stressLabel),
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
                                Text('Jitter: ${item.jitterVal}%', style: const TextStyle(fontSize: 10)),
                                Text('Shimmer: ${item.shimmerVal}%', style: const TextStyle(fontSize: 10)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: AppDimensions.xl),

              // Quick Priority Tasks
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Priority Tasks', style: theme.textTheme.titleMedium),
                  TextButton(
                    onPressed: () {
                      if (onNavigateTab != null) onNavigateTab!(2);
                    },
                    child: const Text('Manage'),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.sm),
              Consumer<TaskController>(
                builder: (context, taskCtrl, _) {
                  final tasks = taskCtrl.tasks.take(3).toList();
                  if (tasks.isEmpty) {
                    return const Text('No tasks available.');
                  }
                  return Column(
                    children: tasks.map((t) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppDimensions.sm),
                        child: AppCard(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          child: Row(
                            children: [
                              Checkbox(
                                value: t.status == TaskStatus.completed,
                                activeColor: AppColors.flowState,
                                onChanged: (_) => taskCtrl.toggleComplete(t.taskId),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      t.title,
                                      style: theme.textTheme.titleSmall?.copyWith(
                                        decoration: t.status == TaskStatus.completed
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                    Text(
                                      '${t.difficultyLabel} Difficulty - ${t.velocityScore.toStringAsFixed(1)} Velocity',
                                      style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.timer_outlined, size: 20),
                                onPressed: () {
                                  Navigator.pushNamed(
                                    context,
                                    AppRoutes.focusTimer,
                                    arguments: t,
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: AppDimensions.xxl),
            ],
          ),
        ),
      ),
    );
  }
}
