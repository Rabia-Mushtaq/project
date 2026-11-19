import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/models/task_model.dart';
import '../../../routes/app_routes.dart';
import '../controllers/task_controller.dart';
import 'create_task_sheet.dart';

class TasksView extends StatefulWidget {
  final VoidCallback? onOpenDrawer;

  const TasksView({super.key, this.onOpenDrawer});

  @override
  State<TasksView> createState() => _TasksViewState();
}

class _TasksViewState extends State<TasksView> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _openTaskSheet(BuildContext context, [TaskModel? task]) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CreateTaskSheet(taskToEdit: task),
    );
  }

  void _confirmDelete(BuildContext context, TaskModel task) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Task'),
        content: Text('Are you sure you want to delete "${task.title}"? This action is permanent in SQLite.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () {
              context.read<TaskController>().deleteTask(task.taskId);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Task "${task.title}" deleted.')),
              );
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Color _getPriorityColor(String priority) {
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final taskCtrl = context.watch<TaskController>();

    final allTasks = taskCtrl.tasks;
    final pendingTasks = taskCtrl.pendingTasks;
    final completedTasks = taskCtrl.completedTasks;

    return Scaffold(
      appBar: AppBar(
        leading: widget.onOpenDrawer != null
            ? IconButton(
                icon: const Icon(Icons.menu_rounded),
                tooltip: 'Open navigation',
                onPressed: widget.onOpenDrawer,
              )
            : null,
        title: const Text('CogniVoice Tasks'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Sync with Backend',
            onPressed: () => taskCtrl.loadTasks(),
          ),
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: 'Add Task',
            onPressed: () => _openTaskSheet(context),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.6),
          tabs: [
            Tab(text: 'All (${allTasks.length})'),
            Tab(text: 'Pending (${pendingTasks.length})'),
            Tab(text: 'Completed (${completedTasks.length})'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_task_rounded),
        label: const Text('New Task'),
        onPressed: () => _openTaskSheet(context),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search Input
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: TextField(
                onChanged: taskCtrl.setSearchQuery,
                decoration: InputDecoration(
                  hintText: 'Search tasks by title or description...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: taskCtrl.searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          onPressed: () => taskCtrl.setSearchQuery(''),
                        )
                      : null,
                ),
              ),
            ),

            // Priority Filter Bar
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
              child: Row(
                children: [
                  const Text('Priority: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(width: 6),
                  ...['All', 'Low', 'Medium', 'High'].map((p) {
                    final isSel = taskCtrl.priorityFilter.toLowerCase() == p.toLowerCase();
                    return Padding(
                      padding: const EdgeInsets.only(right: 6.0),
                      child: FilterChip(
                        label: Text(p),
                        selected: isSel,
                        selectedColor: AppColors.primary.withValues(alpha: 0.2),
                        checkmarkColor: AppColors.primary,
                        onSelected: (_) => taskCtrl.setPriorityFilter(p),
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 4),

            // Tab Views: All, Pending, Completed
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildTaskList(context, allTasks, taskCtrl, 'No tasks available'),
                  _buildTaskList(context, pendingTasks, taskCtrl, 'No pending tasks. Great job!'),
                  _buildTaskList(context, completedTasks, taskCtrl, 'No completed tasks yet'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskList(
    BuildContext context,
    List<TaskModel> taskList,
    TaskController taskCtrl,
    String emptyMessage,
  ) {
    final theme = Theme.of(context);

    if (taskList.isEmpty) {
      return EmptyStateView(
        title: emptyMessage,
        description: 'Create a new cognitive workload task or adjust your search filter.',
        icon: Icons.task_alt_outlined,
        actionLabel: 'Create Task',
        onAction: () => _openTaskSheet(context),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
      itemCount: taskList.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
      itemBuilder: (context, index) {
        final task = taskList[index];
        final priorityColor = _getPriorityColor(task.priority);
        final elapsed = task.elapsedSecondsAt(DateTime.now());

        return AppCard(
          padding: const EdgeInsets.all(12),
          onTap: () => Navigator.pushNamed(
            context,
            AppRoutes.taskDetail,
            arguments: task,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Checkbox to mark complete / pending
                  Checkbox(
                    value: task.isCompleted,
                    activeColor: AppColors.flowState,
                    onChanged: (_) => taskCtrl.toggleComplete(task.taskId),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                            color: task.isCompleted ? theme.textTheme.bodySmall?.color : null,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (task.description.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            task.description,
                            style: theme.textTheme.bodySmall,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        if (task.dueDate != null) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(Icons.access_time_rounded, size: 12, color: theme.hintColor),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Due: ${DateFormat('MMM dd, yyyy - hh:mm a').format(task.dueDate!)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (elapsed > 0 || task.isTimerRunning) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                task.isTimerRunning ? Icons.timer_rounded : Icons.timelapse_rounded,
                                size: 12,
                                color: task.isTimerRunning ? AppColors.primaryLight : theme.hintColor,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Time: ${Formatters.formatDurationSeconds(elapsed)}${task.isTimerRunning ? ' (running)' : ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 11,
                                    color: task.isTimerRunning ? AppColors.primaryLight : null,
                                    fontWeight: task.isTimerRunning ? FontWeight.w600 : null,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  // Edit & Delete actions
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert_rounded, size: 20),
                    onSelected: (val) {
                      if (val == 'edit') {
                        _openTaskSheet(context, task);
                      } else if (val == 'delete') {
                        _confirmDelete(context, task);
                      } else if (val == 'toggle') {
                        taskCtrl.toggleComplete(task.taskId);
                      }
                    },
                    itemBuilder: (ctx) => [
                      PopupMenuItem(
                        value: 'toggle',
                        child: Row(
                          children: [
                            Icon(
                              task.isCompleted ? Icons.radio_button_unchecked : Icons.check_circle_outline,
                              size: 18,
                              color: AppColors.flowState,
                            ),
                            const SizedBox(width: 8),
                            Text(task.isCompleted ? 'Mark Pending' : 'Mark Completed'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            const Icon(Icons.edit_outlined, size: 18),
                            const SizedBox(width: 8),
                            const Text('Edit Task'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                            const SizedBox(width: 8),
                            const Text('Delete Task', style: TextStyle(color: AppColors.error)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const Divider(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        // Priority Badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: priorityColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: priorityColor.withValues(alpha: 0.4)),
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
                        // Estimated Time Badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.secondary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: AppColors.secondary.withValues(alpha: 0.35)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.schedule_rounded, size: 11, color: AppColors.secondary),
                              const SizedBox(width: 4),
                              Text(
                                '${task.estimatedMinutes}m est',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.secondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Status Badge
                        StatusBadge(
                          label: task.isCompleted ? 'Completed' : 'Pending',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Focus Timer button
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                      foregroundColor: AppColors.primaryLight,
                      minimumSize: const Size(90, 30),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 16),
                    label: const Text('Focus', style: TextStyle(fontSize: 11)),
                    onPressed: () {
                      taskCtrl.setActiveTaskForTimer(task);
                      Navigator.pushNamed(
                        context,
                        AppRoutes.taskDetail,
                        arguments: task,
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
