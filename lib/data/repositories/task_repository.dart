import '../mock/mock_tasks.dart';
import '../models/task_model.dart';
import '../services/api_service.dart';

class TaskRepository {
  final ApiService _apiService;
  final List<TaskModel> _tasks = List.from(mockTasks);

  TaskRepository({ApiService? apiService}) : _apiService = apiService ?? ApiService();

  Future<List<TaskModel>> getTasks({
    String? query,
    TaskDifficulty? difficulty,
    String? priority,
    TaskStatus? status,
  }) async {
    try {
      final backendStatus = status == TaskStatus.completed
          ? 'completed'
          : (status == TaskStatus.todo ? 'pending' : null);
      final backendPriority = priority ?? (difficulty != null
          ? (difficulty == TaskDifficulty.low ? 'Low' : (difficulty == TaskDifficulty.high ? 'High' : 'Medium'))
          : null);

      final backendTasks = await _apiService.getTasks(
        status: backendStatus,
        priority: backendPriority,
      );

      // If backend returns tasks, sync our local in-memory cache
      if (backendTasks.isNotEmpty) {
        _tasks.clear();
        _tasks.addAll(backendTasks);
      }
    } catch (_) {
      // Backend not running or offline; proceed gracefully with local in-memory cache
    }

    var result = List<TaskModel>.from(_tasks);

    if (query != null && query.trim().isNotEmpty) {
      final q = query.toLowerCase().trim();
      result = result.where((t) =>
        t.title.toLowerCase().contains(q) ||
        t.description.toLowerCase().contains(q),
      ).toList();
    }

    if (priority != null && priority.isNotEmpty && priority.toLowerCase() != 'all') {
      result = result.where((t) => t.priority.toLowerCase() == priority.toLowerCase()).toList();
    } else if (difficulty != null) {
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
    String? priority,
    DateTime? dueDate,
  }) async {
    final finalPriority = priority ?? (difficulty == TaskDifficulty.low ? 'Low' : (difficulty == TaskDifficulty.high ? 'High' : 'Medium'));
    
    try {
      final created = await _apiService.createTask(
        title: title,
        description: description,
        priority: finalPriority,
        dueDate: dueDate,
        difficultyWeight: difficulty == TaskDifficulty.low ? 1 : (difficulty == TaskDifficulty.high ? 3 : 2),
      );
      _tasks.insert(0, created);
      return created;
    } catch (_) {
      // Fallback local creation
      final newTask = TaskModel(
        taskId: 't_${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        description: description,
        difficulty: difficulty,
        priority: finalPriority,
        status: TaskStatus.todo,
        dueDate: dueDate,
        createdAt: DateTime.now(),
      );
      _tasks.insert(0, newTask);
      return newTask;
    }
  }

  Future<TaskModel> updateTask(TaskModel updated) async {
    try {
      final serverUpdated = await _apiService.updateTask(updated);
      final index = _tasks.indexWhere((t) => t.taskId == updated.taskId);
      if (index != -1) {
        _tasks[index] = serverUpdated;
      }
      return serverUpdated;
    } catch (_) {
      final index = _tasks.indexWhere((t) => t.taskId == updated.taskId);
      if (index != -1) {
        _tasks[index] = updated;
        return updated;
      }
      throw Exception('Task not found');
    }
  }

  Future<void> deleteTask(String taskId) async {
    try {
      await _apiService.deleteTask(taskId);
    } catch (_) {}
    _tasks.removeWhere((t) => t.taskId == taskId);
  }

  Future<TaskModel> toggleComplete(String taskId) async {
    try {
      final toggled = await _apiService.toggleComplete(taskId);
      final index = _tasks.indexWhere((t) => t.taskId == taskId);
      if (index != -1) {
        _tasks[index] = toggled;
      } else {
        _tasks.insert(0, toggled);
      }
      return toggled;
    } catch (_) {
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
  }

  Future<TaskModel> completeTaskWithTimer({
    required String taskId,
    required int elapsedSeconds,
  }) async {
    final index = _tasks.indexWhere((t) => t.taskId == taskId);
    if (index != -1) {
      final cur = _tasks[index];
      final minutes = elapsedSeconds > 0 ? elapsedSeconds / 60.0 : 1.0;
      final calculatedVelocity = (cur.difficultyWeight * 10.0) / (minutes > 0 ? minutes : 1.0);
      final clampedVelocity = calculatedVelocity.clamp(1.0, 10.0);

      final updated = cur.copyWith(
        status: TaskStatus.completed,
        elapsedSeconds: elapsedSeconds,
        endTime: DateTime.now(),
        velocityScore: clampedVelocity,
      );

      return await updateTask(updated);
    }
    throw Exception('Task not found');
  }
}
