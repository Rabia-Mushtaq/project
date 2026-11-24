import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/app_card.dart';
import '../../../data/models/task_model.dart';
import '../../../routes/app_routes.dart';
import '../../tasks/controllers/task_controller.dart';
import '../controllers/daily_plan_controller.dart';

class DailyPlanCard extends StatelessWidget {
  final DailyPlanController dailyPlan;
  final VoidCallback onEditPlan;

  const DailyPlanCard({
    super.key,
    required this.dailyPlan,
    required this.onEditPlan,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final tasks = dailyPlan.plannedTasks;
    final completed = tasks.where((task) => task.isCompleted).length;
    final progress = tasks.isEmpty ? 0.0 : completed / tasks.length;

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
                      "Today's Plan",
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.xs),
                    Text(
                      DateFormat('EEEE, MMM d').format(DateTime.now()),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.sm,
                  vertical: AppDimensions.xs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.flowState.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
                ),
                child: Text(
                  '$completed/${tasks.length} done',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.flowState,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: AppColors.flowState.withValues(alpha: 0.14),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.flowState),
            ),
          ),
          const SizedBox(height: AppDimensions.md),
          if (tasks.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppDimensions.base),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
              ),
              child: Text(
                'No tasks in today plan. Add tasks to build your plan.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: tasks.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.xs),
              itemBuilder: (context, index) {
                final task = tasks[index];
                return _PlanTaskTile(task: task);
              },
            ),
          const SizedBox(height: AppDimensions.md),
          OutlinedButton.icon(
            onPressed: onEditPlan,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 44),
              side: BorderSide(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              ),
            ),
            icon: const Icon(Icons.edit_calendar_outlined, size: 18),
            label: const Text('Edit today plan'),
          ),
        ],
      ),
    );
  }
}

class _PlanTaskTile extends StatelessWidget {
  final TaskModel task;

  const _PlanTaskTile({required this.task});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final taskController = context.read<TaskController>();
    final priorityColor = _priorityColor(task.priority);

    return Material(
      color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
        side: BorderSide(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        minLeadingWidth: 24,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.sm,
          vertical: AppDimensions.xs,
        ),
        leading: Transform.scale(
          scale: 0.9,
          child: Checkbox(
            value: task.isCompleted,
            onChanged: (_) => taskController.toggleComplete(task.taskId),
          ),
        ),
        title: Text(
          task.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            decoration: task.isCompleted ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Row(
          children: [
            Icon(Icons.flag_outlined, size: 12, color: priorityColor),
            const SizedBox(width: AppDimensions.xs),
            Text(
              task.priority,
              style: theme.textTheme.labelSmall?.copyWith(
                color: priorityColor,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (task.dueDate != null) ...[
              const SizedBox(width: AppDimensions.sm),
              Expanded(
                child: Text(
                  DateFormat('HH:mm').format(task.dueDate!.toLocal()),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall,
                ),
              ),
            ],
          ],
        ),
        onTap: () {
          Navigator.pushNamed(context, AppRoutes.taskDetail, arguments: task);
        },
      ),
    );
  }

  Color _priorityColor(String priority) {
    final value = priority.toLowerCase();
    if (value == 'high') return AppColors.highStress;
    if (value == 'low') return AppColors.lowStress;
    return AppColors.moderateStress;
  }
}
