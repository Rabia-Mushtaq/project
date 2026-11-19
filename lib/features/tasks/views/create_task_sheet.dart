import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/task_time_config.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../data/models/task_model.dart';
import '../controllers/task_controller.dart';

class CreateTaskSheet extends StatefulWidget {
  final TaskModel? taskToEdit;

  const CreateTaskSheet({super.key, this.taskToEdit});

  @override
  State<CreateTaskSheet> createState() => _CreateTaskSheetState();
}

class _CreateTaskSheetState extends State<CreateTaskSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descController;
  late TextEditingController _estimatedTimeController;
  late String _selectedPriority; // 'Low', 'Medium', 'High'
  late String _selectedDifficulty; // 'Easy', 'Medium', 'Hard'
  late int _estimatedMinutes;
  bool _isCustomEstimatedTime = false;
  DateTime? _selectedDueDate;
  bool _isSubmitting = false;

  bool get isEditing => widget.taskToEdit != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.taskToEdit?.title ?? '');
    _descController = TextEditingController(text: widget.taskToEdit?.description ?? '');

    final existingPriority = widget.taskToEdit?.priority ?? 'Medium';
    _selectedPriority = existingPriority;

    if (existingPriority.toLowerCase() == 'low' || existingPriority.toLowerCase() == 'easy') {
      _selectedDifficulty = 'Easy';
    } else if (existingPriority.toLowerCase() == 'high' || existingPriority.toLowerCase() == 'hard') {
      _selectedDifficulty = 'Hard';
    } else {
      _selectedDifficulty = 'Medium';
    }

    final initialEstimated = widget.taskToEdit?.estimatedMinutes ?? TaskTimeConfig.defaultMinutesFor(_selectedDifficulty);
    _estimatedMinutes = initialEstimated;
    _isCustomEstimatedTime = widget.taskToEdit != null &&
        widget.taskToEdit?.estimatedMinutes != TaskTimeConfig.defaultMinutesFor(_selectedDifficulty);
    _estimatedTimeController = TextEditingController(text: _estimatedMinutes.toString());
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _estimatedTimeController.dispose();
    super.dispose();
  }

  void _onDifficultySelected(String diff) {
    setState(() {
      _selectedDifficulty = diff;
      _selectedPriority = diff == 'Easy' ? 'Low' : (diff == 'Hard' ? 'High' : 'Medium');
      // Update automatically suggested time unless user manually customized it
      if (!_isCustomEstimatedTime) {
        _estimatedMinutes = TaskTimeConfig.defaultMinutesFor(diff);
        _estimatedTimeController.text = _estimatedMinutes.toString();
      }
    });
  }

  void _adjustEstimatedTime(int deltaMinutes) {
    final newTime = (_estimatedMinutes + deltaMinutes).clamp(5, 720);
    setState(() {
      _estimatedMinutes = newTime;
      _isCustomEstimatedTime = true;
      _estimatedTimeController.text = _estimatedMinutes.toString();
    });
  }

  void _resetEstimatedTimeToDefault() {
    setState(() {
      _isCustomEstimatedTime = false;
      _estimatedMinutes = TaskTimeConfig.defaultMinutesFor(_selectedDifficulty);
      _estimatedTimeController.text = _estimatedMinutes.toString();
    });
  }

  Future<void> _pickDueDateTime() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDueDate ?? now,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 365 * 5)),
    );

    if (pickedDate != null && mounted) {
      final pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_selectedDueDate ?? now),
      );

      if (pickedTime != null && mounted) {
        setState(() {
          _selectedDueDate = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            pickedTime.hour,
            pickedTime.minute,
          );
        });
      } else {
        setState(() {
          _selectedDueDate = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            23,
            59,
          );
        });
      }
    }
  }

  void _saveTask() async {
    if (_formKey.currentState?.validate() ?? false) {
      setState(() => _isSubmitting = true);
      final taskCtrl = context.read<TaskController>();

      final parsedCustomMinutes = int.tryParse(_estimatedTimeController.text.trim());
      final finalMinutes = parsedCustomMinutes ?? _estimatedMinutes;

      if (isEditing) {
        final updated = widget.taskToEdit!.copyWith(
          title: _titleController.text.trim(),
          description: _descController.text.trim(),
          priority: _selectedPriority,
          dueDate: _selectedDueDate,
          estimatedMinutes: finalMinutes,
        );
        await taskCtrl.updateTask(updated);
      } else {
        await taskCtrl.addTask(
          title: _titleController.text.trim(),
          description: _descController.text.trim(),
          priority: _selectedPriority,
          dueDate: _selectedDueDate,
          estimatedMinutes: finalMinutes,
        );
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isEditing ? 'Task updated successfully.' : 'Task created and stored in SQLite backend.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: AppDimensions.modalPadding,
        decoration: BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppDimensions.radiusXl),
          ),
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: AppColors.darkBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Text(
                  isEditing ? 'Edit Task' : 'Create Task',
                  style: theme.textTheme.displayMedium?.copyWith(fontSize: 20),
                ),
                const SizedBox(height: AppDimensions.xs),
                Text(
                  'Set difficulty and due date with automated time allocation.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: AppDimensions.lg),
                CustomTextField(
                  controller: _titleController,
                  label: 'Task Title',
                  hint: 'e.g. Implement WavLM AI Inference Pipeline',
                  prefixIcon: Icons.title_rounded,
                  validator: (v) => Validators.requiredField(v, 'Title'),
                ),
                const SizedBox(height: AppDimensions.base),
                CustomTextField(
                  controller: _descController,
                  label: 'Description & Notes',
                  hint: 'Define task details and completion criteria...',
                  prefixIcon: Icons.notes_rounded,
                  maxLines: 2,
                ),
                const SizedBox(height: AppDimensions.base),

                // Difficulty Selection: Easy (30m), Medium (60m), Hard (120m)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Task Difficulty', style: theme.textTheme.titleSmall),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _isCustomEstimatedTime ? 'Customized Time' : 'Auto-Allocating Time',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryLight,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.sm),
                Row(
                  children: [
                    _PriorityChip(
                      label: 'Easy (30m)',
                      priority: 'Easy',
                      isSelected: _selectedDifficulty == 'Easy',
                      color: AppColors.flowState,
                      onSelect: () => _onDifficultySelected('Easy'),
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    _PriorityChip(
                      label: 'Medium (60m)',
                      priority: 'Medium',
                      isSelected: _selectedDifficulty == 'Medium',
                      color: AppColors.moderateStress,
                      onSelect: () => _onDifficultySelected('Medium'),
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    _PriorityChip(
                      label: 'Hard (120m)',
                      priority: 'Hard',
                      isSelected: _selectedDifficulty == 'Hard',
                      color: AppColors.highStress,
                      onSelect: () => _onDifficultySelected('Hard'),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.base),

                // Estimated Completion Time (Automatic Allocation + Manual Editing)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.schedule_rounded, size: 16, color: AppColors.primaryLight),
                        const SizedBox(width: 6),
                        Text('Estimated Focus Time', style: theme.textTheme.titleSmall),
                      ],
                    ),
                    if (_isCustomEstimatedTime)
                      GestureDetector(
                        onTap: _resetEstimatedTimeToDefault,
                        child: Text(
                          'Reset (${TaskTimeConfig.defaultMinutesFor(_selectedDifficulty)}m)',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.secondary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppDimensions.xs),
                Text(
                  'Automatically suggested by difficulty. You can edit this estimated time.',
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                ),
                const SizedBox(height: AppDimensions.sm),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: theme.scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                    border: Border.all(color: AppColors.darkBorder),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline_rounded, size: 22),
                        color: AppColors.primaryLight,
                        onPressed: () => _adjustEstimatedTime(-15),
                        tooltip: 'Decrease 15 mins',
                      ),
                      Expanded(
                        child: Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 60,
                                child: TextField(
                                  controller: _estimatedTimeController,
                                  keyboardType: TextInputType.number,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(vertical: 4),
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                  ),
                                  onChanged: (val) {
                                    final parsed = int.tryParse(val.trim());
                                    if (parsed != null && parsed > 0) {
                                      setState(() {
                                        _estimatedMinutes = parsed;
                                        _isCustomEstimatedTime = true;
                                      });
                                    }
                                  },
                                ),
                              ),
                              Text(
                                'mins (${TaskTimeConfig.formatMinutes(_estimatedMinutes)})',
                                style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline_rounded, size: 22),
                        color: AppColors.primaryLight,
                        onPressed: () => _adjustEstimatedTime(15),
                        tooltip: 'Increase 15 mins',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.base),

                // Due Date & Time Picker
                Text('Due Date & Time', style: theme.textTheme.titleSmall),
                const SizedBox(height: AppDimensions.sm),
                InkWell(
                  onTap: _pickDueDateTime,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: theme.scaffoldBackgroundColor,
                      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                      border: Border.all(color: AppColors.darkBorder),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_rounded, size: 18, color: AppColors.primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _selectedDueDate != null
                                ? DateFormat('MMM dd, yyyy - hh:mm a').format(_selectedDueDate!)
                                : 'Select due date and time (optional)',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: _selectedDueDate != null ? null : theme.hintColor,
                            ),
                          ),
                        ),
                        if (_selectedDueDate != null)
                          IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () => setState(() => _selectedDueDate = null),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.xl),

                CustomButton(
                  label: isEditing ? 'Update Task' : 'Save Task',
                  isLoading: _isSubmitting,
                  icon: isEditing ? Icons.save_rounded : Icons.check_rounded,
                  onPressed: _saveTask,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PriorityChip extends StatelessWidget {
  final String label;
  final String priority;
  final bool isSelected;
  final Color color;
  final VoidCallback onSelect;

  const _PriorityChip({
    required this.label,
    required this.priority,
    required this.isSelected,
    required this.color,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onSelect,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? color.withValues(alpha: 0.2) : Colors.transparent,
            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
            border: Border.all(
              color: isSelected ? color : AppColors.darkBorder,
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? color : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
