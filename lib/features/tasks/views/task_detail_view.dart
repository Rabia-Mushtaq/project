import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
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

class TaskDetailView extends StatefulWidget {
  final TaskModel? task;

  const TaskDetailView({super.key, this.task});

  @override
  State<TaskDetailView> createState() => _TaskDetailViewState();
}

class _TaskDetailViewState extends State<TaskDetailView> {
  @override
  void initState() {
    super.initState();
    final task = widget.task;
    if (task != null) {
      Future.microtask(() {
        if (!mounted) return;
        context.read<TaskController>().setActiveTaskForTimer(task);
      });
    }
  }

  TaskModel? _resolveTask(TaskController ctrl) {
    final source = widget.task ?? ctrl.activeTask;
    if (source == null) return null;

    for (final task in ctrl.tasks) {
      if (task.taskId == source.taskId) return task;
    }
    if (ctrl.activeTask?.taskId == source.taskId) return ctrl.activeTask;
    return source;
  }

  Future<void> _confirmDelete(BuildContext context, TaskModel task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Task'),
        content: Text(
          'Are you sure you want to delete "${task.title}"? This action is permanent.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await context.read<TaskController>().deleteTask(task.taskId);
      if (context.mounted) Navigator.pop(context);
    }
  }

  Future<void> _handlePause(BuildContext context, TaskController ctrl) async {
    await ctrl.pauseTimer();
    if (!context.mounted) return;
    final choice = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Timer Paused'),
        content: const Text(
          'Do you want to keep this task pending or mark it complete?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep Pending'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Complete'),
          ),
        ],
      ),
    );

    if (choice == null || !context.mounted) return;

    final saved = await ctrl.stopTimer(markComplete: choice);
    if (saved == null || !context.mounted) return;
    await _logAndShowSession(
      context,
      saved,
      statusLabel: saved.isCompleted ? 'Completed' : 'Pending',
    );
  }

  Future<void> _handleStop(BuildContext context, TaskController ctrl) async {
    final choice = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Stop Timer'),
        content: const Text('Do you want to mark this task as completed?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep Pending'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Complete'),
          ),
        ],
      ),
    );

    if (choice == null) return;

    final saved = await ctrl.stopTimer(markComplete: choice);
    if (saved == null || !context.mounted) return;
    await _logAndShowSession(
      context,
      saved,
      statusLabel: saved.isCompleted ? 'Completed' : 'Pending',
    );
  }

  Future<void> _logAndShowSession(
    BuildContext context,
    TaskModel saved, {
    required String statusLabel,
  }) async {
    final dashboard = context.read<DashboardController>();
    final prodRepo = context.read<ProductivityRepository>();

    await prodRepo.correlateAndLog(
      stressIndex: dashboard.currentStressIndex,
      taskVelocity: saved.velocityScore,
      taskId: saved.taskId,
      taskTitle: saved.title,
    );

    await dashboard.refresh();

    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.stars_rounded, color: AppColors.flowState),
            SizedBox(width: 8),
            Flexible(child: Text('Session Recorded')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Time recorded: ${Formatters.formatDurationSeconds(saved.elapsedSeconds)}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text('Status: $statusLabel'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ctrl = context.watch<TaskController>();
    final task = _resolveTask(ctrl);

    if (task == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Task Timer')),
        body: const Center(child: Text('No task selected.')),
      );
    }

    final isActive = ctrl.activeTask?.taskId == task.taskId;
    final seconds = isActive
        ? ctrl.timerSeconds
        : task.elapsedSecondsAt(DateTime.now());
    final isRunning = isActive && ctrl.isTimerRunning;
    final priorityColor = _priorityColor(task.priority);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Timer'),
        actions: [
          IconButton(
            tooltip: 'Delete Task',
            icon: const Icon(Icons.delete_outline, color: AppColors.error),
            onPressed: () => _confirmDelete(context, task),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppDimensions.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        StatusBadge(
                          label: task.isCompleted
                              ? 'Completed'
                              : (isRunning ? 'Running' : 'Pending'),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: priorityColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: priorityColor.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            '${task.priority} Priority',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: priorityColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    Text(
                      task.title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (task.description.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(task.description, style: theme.textTheme.bodyMedium),
                    ],
                    if (task.dueDate != null) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(
                            Icons.event_rounded,
                            size: 14,
                            color: theme.hintColor,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Due: ${DateFormat('MMM dd, yyyy - hh:mm a').format(task.dueDate!)}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 14,
                          color: AppColors.secondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Estimated Time: ${task.estimatedMinutes} mins',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.secondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.xxl),

              Center(
                child: Container(
                  width: 210,
                  height: 210,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isRunning
                        ? AppColors.primary.withValues(alpha: 0.1)
                        : AppColors.darkCard,
                    border: Border.all(
                      color: isRunning
                          ? AppColors.primaryLight
                          : AppColors.darkBorder,
                      width: 4,
                    ),
                    boxShadow: isRunning
                        ? [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.35),
                              blurRadius: 28,
                              spreadRadius: 3,
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isRunning
                            ? Icons.hourglass_top_rounded
                            : Icons.timer_outlined,
                        size: 30,
                        color: isRunning
                            ? AppColors.secondary
                            : AppColors.darkTextSecondary,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        Formatters.formatDurationSeconds(seconds),
                        style: theme.textTheme.displayLarge?.copyWith(
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                        ),
                      ),
                      Text(
                        isRunning
                            ? 'Recording time'
                            : (seconds > 0 ? 'Paused' : 'Not started'),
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

              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isRunning
                      ? AppColors.warning
                      : AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                ),
                icon: Icon(
                  isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
                ),
                label: Text(
                  isRunning
                      ? 'Pause Timer'
                      : (seconds > 0 ? 'Resume Timer' : 'Start Timer'),
                ),
                onPressed: () {
                  if (isRunning) {
                    _handlePause(context, ctrl);
                  } else {
                    ctrl.startTimer();
                  }
                },
              ),
              const SizedBox(height: AppDimensions.base),
              CustomButton(
                label: 'Stop and Record Time',
                variant: ButtonVariant.outlined,
                icon: Icons.stop_circle_outlined,
                onPressed: seconds > 0
                    ? () => _handleStop(context, ctrl)
                    : null,
              ),
              if (task.velocityScore > 0) ...[
                const SizedBox(height: AppDimensions.base),
                Text(
                  'Last recorded velocity: ${task.velocityScore.toStringAsFixed(1)} items/hr',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: AppDimensions.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Color _priorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'low':
        return AppColors.flowState;
      case 'high':
        return AppColors.highStress;
      case 'medium':
      default:
        return AppColors.moderateStress;
    }
  }
}
