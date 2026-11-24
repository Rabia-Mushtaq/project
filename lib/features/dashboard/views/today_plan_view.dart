import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../routes/app_routes.dart';
import '../../tasks/controllers/task_controller.dart';
import '../controllers/daily_plan_controller.dart';

class TodayPlanView extends StatefulWidget {
  const TodayPlanView({super.key});

  @override
  State<TodayPlanView> createState() => _TodayPlanViewState();
}

class _TodayPlanViewState extends State<TodayPlanView> {
  final Set<String> _selected = <String>{};
  bool _isSaving = false;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    final dailyPlan = context.read<DailyPlanController>();
    _selected.addAll(dailyPlan.taskIds);
    _initialized = true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final taskController = context.watch<TaskController>();
    final dailyPlan = context.watch<DailyPlanController>();
    final tasks = taskController.previousAndTodayPendingTasks;
    final hasTasks = tasks.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Today's Plan"),
      ),
      body: Padding(
        padding: AppDimensions.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select pending tasks from previous dates and today to include in your plan.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
            ),
            const SizedBox(height: AppDimensions.base),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Available tasks',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '${_selected.length} selected',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),
            Expanded(
              child: hasTasks
                  ? ListView.separated(
                      itemCount: tasks.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppDimensions.xs),
                      itemBuilder: (context, index) {
                        final task = tasks[index];
                        final dueDate = task.dueDate?.toLocal();
                        final dueLabel = dueDate == null
                            ? 'No due date'
                            : DateFormat('EEE, MMM d').format(dueDate);
                        final isToday = _isToday(dueDate);
                        return Material(
                          color: isDark
                              ? AppColors.darkSurface
                              : AppColors.lightSurface,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppDimensions.radiusSm),
                            side: BorderSide(
                              color: isDark
                                  ? AppColors.darkBorder
                                  : AppColors.lightBorder,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: CheckboxListTile(
                            value: _selected.contains(task.taskId),
                            onChanged: (checked) {
                              setState(() {
                                if (checked ?? false) {
                                  _selected.add(task.taskId);
                                } else {
                                  _selected.remove(task.taskId);
                                }
                              });
                            },
                            title: Text(
                              task.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${task.priority} priority ? ${isToday ? 'Today' : dueLabel}',
                              style: theme.textTheme.labelSmall,
                            ),
                            controlAffinity: ListTileControlAffinity.leading,
                          ),
                        );
                      },
                    )
                  : Center(
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppDimensions.lg),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkSurface
                              : AppColors.lightSurface,
                          borderRadius:
                              BorderRadius.circular(AppDimensions.radiusSm),
                          border: Border.all(
                            color: isDark
                                ? AppColors.darkBorder
                                : AppColors.lightBorder,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.event_busy_outlined,
                              size: 40,
                              color: isDark
                                  ? AppColors.darkTextMuted
                                  : AppColors.lightTextMuted,
                            ),
                            const SizedBox(height: AppDimensions.sm),
                            Text(
                              'No pending tasks for today or previous dates.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: AppDimensions.xs),
                            Text(
                              'Add tasks in Task Manager to build your plan.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.lightTextSecondary,
                              ),
                            ),
                            const SizedBox(height: AppDimensions.base),
                            CustomButton(
                              label: 'Go to Task Manager',
                              icon: Icons.checklist_rounded,
                              variant: ButtonVariant.outlined,
                              onPressed: () {
                                Navigator.pushNamed(context, AppRoutes.tasks);
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: AppDimensions.md),
            CustomButton(
              label: 'Save today plan',
              icon: Icons.event_available_outlined,
              isLoading: _isSaving,
              onPressed: hasTasks && !_isSaving ? () => _savePlan(dailyPlan) : null,
            ),
            const SizedBox(height: AppDimensions.sm),
          ],
        ),
      ),
    );
  }

  bool _isToday(DateTime? date) {
    if (date == null) return false;
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month && date.day == now.day;
  }

  Future<void> _savePlan(DailyPlanController dailyPlan) async {
    setState(() => _isSaving = true);
    await dailyPlan.savePlan(_selected.toList());
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Today's plan saved.")),
    );
  }
}
