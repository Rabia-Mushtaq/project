import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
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
  late String _selectedPriority;
  DateTime? _selectedDueDate;
  bool _isSubmitting = false;

  bool get isEditing => widget.taskToEdit != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.taskToEdit?.title ?? '');
    _descController = TextEditingController(text: widget.taskToEdit?.description ?? '');
    _selectedPriority = widget.taskToEdit?.priority ?? 'Medium';
    _selectedDueDate = widget.taskToEdit?.dueDate;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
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

      if (isEditing) {
        final updated = widget.taskToEdit!.copyWith(
          title: _titleController.text.trim(),
          description: _descController.text.trim(),
          priority: _selectedPriority,
          dueDate: _selectedDueDate,
        );
        await taskCtrl.updateTask(updated);
      } else {
        await taskCtrl.addTask(
          title: _titleController.text.trim(),
          description: _descController.text.trim(),
          priority: _selectedPriority,
          dueDate: _selectedDueDate,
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
                  'Set priority and due date for persistent task management.',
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

                // Priority Selection: Low, Medium, High
                Text('Task Priority', style: theme.textTheme.titleSmall),
                const SizedBox(height: AppDimensions.sm),
                Row(
                  children: [
                    _PriorityChip(
                      label: 'Low',
                      priority: 'Low',
                      isSelected: _selectedPriority.toLowerCase() == 'low',
                      color: AppColors.flowState,
                      onSelect: () => setState(() => _selectedPriority = 'Low'),
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    _PriorityChip(
                      label: 'Medium',
                      priority: 'Medium',
                      isSelected: _selectedPriority.toLowerCase() == 'medium',
                      color: AppColors.moderateStress,
                      onSelect: () => setState(() => _selectedPriority = 'Medium'),
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    _PriorityChip(
                      label: 'High',
                      priority: 'High',
                      isSelected: _selectedPriority.toLowerCase() == 'high',
                      color: AppColors.highStress,
                      onSelect: () => setState(() => _selectedPriority = 'High'),
                    ),
                  ],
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
