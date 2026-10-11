import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/models/task_model.dart';
import '../../../data/repositories/productivity_repository.dart';
import '../../dashboard/controllers/dashboard_controller.dart';
import '../controllers/task_controller.dart';

class FocusTimerView extends StatelessWidget {
  final TaskModel? task;

  const FocusTimerView({super.key, this.task});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final taskCtrl = context.watch<TaskController>();
    final activeTask = task ?? taskCtrl.activeTask ?? taskCtrl.tasks.first;

    final seconds = taskCtrl.timerSeconds;
    final isRunning = taskCtrl.isTimerRunning;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Focus Stopwatch & Velocity'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppDimensions.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Active Task Card
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        StatusBadge(label: '${activeTask.difficultyLabel} Difficulty'),
                        Text(
                          'Weight: ${activeTask.difficultyWeight}.0x',
                          style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    Text(
                      activeTask.title,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      activeTask.description,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.xxl),

              // Big Circular Stopwatch
              Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isRunning
                      ? AppColors.primary.withValues(alpha: 0.1)
                      : AppColors.darkCard,
                  border: Border.all(
                    color: isRunning ? AppColors.primaryLight : AppColors.darkBorder,
                    width: 5,
                  ),
                  boxShadow: isRunning
                      ? [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.35),
                            blurRadius: 32,
                            spreadRadius: 4,
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isRunning ? Icons.hourglass_top_rounded : Icons.timer_outlined,
                        size: 32,
                        color: isRunning ? AppColors.secondary : AppColors.darkTextSecondary,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        Formatters.formatDurationSeconds(seconds),
                        style: theme.textTheme.displayLarge?.copyWith(
                          fontSize: 42,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                        ),
                      ),
                      Text(
                        isRunning ? 'Focus Mode Active' : 'Timer Paused',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isRunning ? AppColors.flowState : null,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.xxl),

              // Controls: Start/Pause
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isRunning ? AppColors.warning : AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(160, 52),
                    ),
                    icon: Icon(isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded),
                    label: Text(isRunning ? 'Pause Timer' : 'Start Focus'),
                    onPressed: () {
                      if (isRunning) {
                        taskCtrl.pauseTimer();
                      } else {
                        taskCtrl.startTimer();
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.base),

              // Stop & Submit Button
              CustomButton(
                label: 'Stop & Submit Velocity Score',
                variant: ButtonVariant.outlined,
                icon: Icons.check_circle_outline,
                onPressed: () async {
                  final completedTask = await taskCtrl.stopAndSubmitTimer();
                  if (completedTask != null && context.mounted) {
                    final dashboard = context.read<DashboardController>();
                    final prodRepo = context.read<ProductivityRepository>();

                    // Trigger Yerkes-Dodson correlation
                    final prodLog = await prodRepo.correlateAndLog(
                      stressIndex: dashboard.currentStressIndex,
                      taskVelocity: completedTask.velocityScore,
                      taskId: completedTask.taskId,
                      taskTitle: completedTask.title,
                    );

                    await dashboard.refresh();

                    if (context.mounted) {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Row(
                            children: [
                              Icon(Icons.stars_rounded, color: AppColors.flowState),
                              SizedBox(width: 8),
                              Text('Session Completed!'),
                            ],
                          ),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Calculated Task Velocity: ${completedTask.velocityScore.toStringAsFixed(1)} items/hr',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 6),
                              Text('Predicted State: ${prodLog.predictedState}'),
                              const SizedBox(height: 4),
                              Text(
                                'Your session has been plotted on the Yerkes-Dodson curve.',
                                style: Theme.of(ctx).textTheme.bodySmall,
                              ),
                            ],
                          ),
                          actions: [
                            TextButton(
                              onPressed: () {
                                Navigator.pop(ctx);
                                Navigator.pop(context);
                              },
                              child: const Text('Back to Tasks'),
                            ),
                          ],
                        ),
                      );
                    }
                  }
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
