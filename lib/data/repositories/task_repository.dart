import '../mock/mock_tasks.dart';
import '../models/task_model.dart';

class TaskRepository {
  final List<TaskModel> _tasks = List.from(mockTasks);

  Future<List<TaskModel>> getTasks({
    String? query,
    TaskDifficulty? difficulty,
    TaskStatus? status,
  }) async {
    await Future.delayed(const Duration(milliseconds: 250));
    var result = List<TaskModel>.from(_tasks);

    if (query != null && query.trim().isNotEmpty) {
      final q = query.toLowerCase().trim();
      result = result.where((t) =>
        t.title.toLowerCase().contains(q) ||
        t.description.toLowerCase().contains(q),
      ).toList();
    }

    if (difficulty != null) {
      result = result.where((t) => t.difficulty == difficulty).toList();
    }

    if (status != null) {
      result = result.where((t) => t.status == status).toList();
    }

    return result;
  }

  Future<TaskModel> addTask({
    required String title,
    required String description,
    required TaskDifficulty difficulty,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final newTask = TaskModel(
      taskId: 't_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      description: description,
      difficulty: difficulty,
      status: TaskStatus.todo,
      createdAt: DateTime.now(),
    );
    _tasks.insert(0, newTask);
    return newTask;
  }

  Future<TaskModel> updateTask(TaskModel updated) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final index = _tasks.indexWhere((t) => t.taskId == updated.taskId);
    if (index != -1) {
      _tasks[index] = updated;
      return updated;
    }
    throw Exception('Task not found');
  }

  Future<void> deleteTask(String taskId) async {
    await Future.delayed(const Duration(milliseconds: 200));
    _tasks.removeWhere((t) => t.taskId == taskId);
  }

  Future<TaskModel> toggleComplete(String taskId) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final index = _tasks.indexWhere((t) => t.taskId == taskId);
    if (index != -1) {
      final cur = _tasks[index];
      final newStatus = cur.status == TaskStatus.completed
          ? TaskStatus.todo
          : TaskStatus.completed;
      final updated = cur.copyWith(
        status: newStatus,
        endTime: newStatus == TaskStatus.completed ? DateTime.now() : null,
      );
      _tasks[index] = updated;
      return updated;
    }
    throw Exception('Task not found');
  }

  Future<TaskModel> completeTaskWithTimer({
    required String taskId,
    required int elapsedSeconds,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final index = _tasks.indexWhere((t) => t.taskId == taskId);
    if (index != -1) {
      final cur = _tasks[index];
      // Velocity heuristic: (difficulty weight * 3600) / max(elapsedSeconds, 60)
      final minutes = elapsedSeconds > 0 ? elapsedSeconds / 60.0 : 1.0;
      final calculatedVelocity = (cur.difficultyWeight * 10.0) / (minutes > 0 ? minutes : 1.0);
      final clampedVelocity = calculatedVelocity.clamp(1.0, 10.0);

      final updated = cur.copyWith(
        status: TaskStatus.completed,
        elapsedSeconds: elapsedSeconds,
        endTime: DateTime.now(),
        velocityScore: clampedVelocity,
      );
      _tasks[index] = updated;
      return updated;
    }
    throw Exception('Task not found');
  }
}
