import 'package:flutter/material.dart';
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

class TasksView extends StatelessWidget {
  const TasksView({super.key});

  void _openCreateSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CreateTaskSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final taskCtrl = context.watch<TaskController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task & Velocity Manager'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _openCreateSheet(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_task_rounded),
        label: const Text('New Task'),
        onPressed: () => _openCreateSheet(context),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search Input
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
              child: TextField(
                onChanged: taskCtrl.setSearchQuery,
                decoration: InputDecoration(
                  hintText: 'Search tasks by keyword or model...',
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

            // Difficulty & Status Filter Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 6.0),
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('All Tasks'),
                    selected: taskCtrl.difficultyFilter == null && taskCtrl.statusFilter == null,
                    onSelected: (_) {
                      taskCtrl.setDifficultyFilter(null);
                      taskCtrl.setStatusFilter(null);
                    },
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Active'),
                    selected: taskCtrl.statusFilter == TaskStatus.inProgress,
                    onSelected: (sel) => taskCtrl.setStatusFilter(sel ? TaskStatus.inProgress : null),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Completed'),
                    selected: taskCtrl.statusFilter == TaskStatus.completed,
                    onSelected: (sel) => taskCtrl.setStatusFilter(sel ? TaskStatus.completed : null),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('High Difficulty'),
                    selected: taskCtrl.difficultyFilter == TaskDifficulty.high,
                    onSelected: (sel) => taskCtrl.setDifficultyFilter(sel ? TaskDifficulty.high : null),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Tasks List
            Expanded(
              child: taskCtrl.tasks.isEmpty
                  ? EmptyStateView(
                      title: 'No tasks found',
                      description: 'Try adjusting your search query or create a new cognitive focus task.',
                      icon: Icons.task_alt_outlined,
                      actionLabel: 'Create Task',
                      onAction: () => _openCreateSheet(context),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 80),
                      itemCount: taskCtrl.tasks.length,
                      separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.md),
                      itemBuilder: (context, index) {
                        final task = taskCtrl.tasks[index];
                        return Dismissible(
                          key: Key(task.taskId),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            decoration: BoxDecoration(
                              color: AppColors.error,
                              borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
                            ),
                            child: const Icon(Icons.delete_outline, color: Colors.white),
                          ),
                          onDismissed: (_) {
                            taskCtrl.deleteTask(task.taskId);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Task "${task.title}" removed.')),
                            );
                          },
                          child: AppCard(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Checkbox(
                                      value: task.status == TaskStatus.completed,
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
                                              decoration: task.status == TaskStatus.completed
                                                  ? TextDecoration.lineThrough
                                                  : null,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            task.description,
                                            style: theme.textTheme.bodySmall,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppDimensions.sm),
                                const Divider(),
                                const SizedBox(height: AppDimensions.xs),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        StatusBadge(label: '${task.difficultyLabel} Diff'),
                                        const SizedBox(width: 6),
                                        if (task.elapsedSeconds > 0)
                                          Text(
                                            'Time: ${Formatters.formatDurationSeconds(task.elapsedSeconds)}',
                                            style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                                          ),
                                      ],
                                    ),
                                    ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                                        foregroundColor: AppColors.primaryLight,
                                        minimumSize: const Size(100, 34),
                                        padding: const EdgeInsets.symmetric(horizontal: 10),
                                        elevation: 0,
                                      ),
                                      icon: const Icon(Icons.play_arrow_rounded, size: 16),
                                      label: const Text('Focus Timer', style: TextStyle(fontSize: 12)),
                                      onPressed: () {
                                        taskCtrl.setActiveTaskForTimer(task);
                                        Navigator.pushNamed(
                                          context,
                                          AppRoutes.focusTimer,
                                          arguments: task,
                                        );
                                      },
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
          ],
        ),
      ),
    );
  }
}
