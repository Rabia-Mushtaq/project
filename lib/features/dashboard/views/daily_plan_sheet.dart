import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../tasks/controllers/task_controller.dart';
import '../controllers/daily_plan_controller.dart';

class DailyPlanSheet extends StatefulWidget {
  final DailyPlanController dailyPlan;
  final TaskController taskController;

  const DailyPlanSheet({
    super.key,
    required this.dailyPlan,
    required this.taskController,
  });

  @override
  State<DailyPlanSheet> createState() => _DailyPlanSheetState();
}

class _DailyPlanSheetState extends State<DailyPlanSheet> {
  final TextEditingController _titleController = TextEditingController();
  final Set<String> _selected = <String>{};
  String _priority = 'Medium';
  bool _isAdding = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selected.addAll(widget.dailyPlan.taskIds);
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final pending = widget.taskController.todayPendingTasks;

    return SingleChildScrollView(
      padding: EdgeInsets.only(
        left: AppDimensions.base,
        right: AppDimensions.base,
        top: AppDimensions.sm,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppDimensions.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.base),
          Row(
            children: [
              Expanded(
                child: Text(
                  "Create today's plan",
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.xs),
          Text(
            'Select pending tasks due today or add a new task for today.',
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
          const SizedBox(height: AppDimensions.xs),
          if (pending.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppDimensions.base),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
              ),
              child: Text(
                'No pending tasks due today. Add a new task below.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: pending.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AppDimensions.xs),
              itemBuilder: (context, index) {
                final task = pending[index];
                return Material(
                  color: isDark
                      ? AppColors.darkSurface
                      : AppColors.lightSurface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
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
                      '${task.priority} priority',
                      style: theme.textTheme.labelSmall,
                    ),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                );
              },
            ),
          const SizedBox(height: AppDimensions.base),
          const Divider(),
          const SizedBox(height: AppDimensions.sm),
          Text(
            'Add a new task for today',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          TextField(
            controller: _titleController,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Task title',
              hintText: 'Example: Review stress report',
              prefixIcon: Icon(Icons.task_alt_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          DropdownButtonFormField<String>(
            initialValue: _priority,
            decoration: const InputDecoration(
              labelText: 'Priority',
              prefixIcon: Icon(Icons.flag_outlined),
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'Low', child: Text('Low')),
              DropdownMenuItem(value: 'Medium', child: Text('Medium')),
              DropdownMenuItem(value: 'High', child: Text('High')),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _priority = value);
            },
          ),
          const SizedBox(height: AppDimensions.sm),
          CustomButton(
            label: 'Add task to plan',
            icon: Icons.add,
            variant: ButtonVariant.outlined,
            isLoading: _isAdding,
            onPressed: _isAdding ? null : () => _addTask(),
          ),
          const SizedBox(height: AppDimensions.md),
          CustomButton(
            label: 'Save today plan',
            icon: Icons.event_available_outlined,
            isLoading: _isSaving,
            onPressed: _isSaving ? null : () => _savePlan(),
          ),
        ],
      ),
    );
  }

  Future<void> _addTask() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a task title first.')),
      );
      return;
    }

    setState(() => _isAdding = true);
    try {
      final now = DateTime.now();
      final dueDate = DateTime(now.year, now.month, now.day, 23, 59);
      final task = await widget.taskController.addTask(
        title: title,
        description: '',
        priority: _priority,
        dueDate: dueDate,
      );
      if (!mounted) return;
      setState(() {
        _selected.add(task.taskId);
        _titleController.clear();
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not add task. Try again.')),
      );
    } finally {
      if (mounted) setState(() => _isAdding = false);
    }
  }

  Future<void> _savePlan() async {
    setState(() => _isSaving = true);
    await widget.dailyPlan.savePlan(_selected.toList());
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text("Today's plan saved.")));
  }
}
