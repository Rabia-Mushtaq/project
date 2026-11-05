import 'dart:async';
import 'package:flutter/material.dart';
import '../../../data/models/task_model.dart';
import '../../../data/repositories/task_repository.dart';

class TaskController extends ChangeNotifier {
  final TaskRepository _repo;

  TaskController(this._repo) {
    loadTasks();
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  List<TaskModel> _tasks = [];
  List<TaskModel> get tasks => _tasks;

  List<TaskModel> get pendingTasks => _tasks.where((t) => t.isPending).toList();
  List<TaskModel> get completedTasks => _tasks.where((t) => t.isCompleted).toList();

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  String _priorityFilter = 'All'; // All, Low, Medium, High
  String get priorityFilter => _priorityFilter;

  TaskStatus? _statusFilter; // null means All, TaskStatus.todo, TaskStatus.completed
  TaskStatus? get statusFilter => _statusFilter;

  // Focus Timer state
  TaskModel? _activeTask;
  TaskModel? get activeTask => _activeTask;

  int _timerSeconds = 0;
  int get timerSeconds => _timerSeconds;

  bool _isTimerRunning = false;
  bool get isTimerRunning => _isTimerRunning;
  Timer? _timer;

  Future<void> loadTasks() async {
    _isLoading = true;
    notifyListeners();

    _tasks = await _repo.getTasks(
      query: _searchQuery,
      priority: _priorityFilter == 'All' ? null : _priorityFilter,
      status: _statusFilter,
    );

    _isLoading = false;
    notifyListeners();
  }

  void setSearchQuery(String q) {
    _searchQuery = q;
    loadTasks();
  }

  void setPriorityFilter(String p) {
    _priorityFilter = p;
    loadTasks();
  }

  void setStatusFilter(TaskStatus? s) {
    _statusFilter = s;
    loadTasks();
  }

  Future<void> addTask({
    required String title,
    required String description,
    required String priority,
    DateTime? dueDate,
  }) async {
    TaskDifficulty diff = TaskDifficulty.medium;
    if (priority.toLowerCase() == 'low') diff = TaskDifficulty.low;
    if (priority.toLowerCase() == 'high') diff = TaskDifficulty.high;

    await _repo.addTask(
      title: title,
      description: description,
      difficulty: diff,
      priority: priority,
      dueDate: dueDate,
    );
    await loadTasks();
  }

  Future<void> updateTask(TaskModel updated) async {
    await _repo.updateTask(updated);
    await loadTasks();
  }

  Future<void> deleteTask(String taskId) async {
    await _repo.deleteTask(taskId);
    await loadTasks();
  }

  Future<void> toggleComplete(String taskId) async {
    await _repo.toggleComplete(taskId);
    await loadTasks();
  }

  void setActiveTaskForTimer(TaskModel task) {
    _activeTask = task;
    _timerSeconds = task.elapsedSeconds;
    _isTimerRunning = false;
    _timer?.cancel();
    notifyListeners();
  }

  void startTimer() {
    if (_isTimerRunning) return;
    _isTimerRunning = true;
    notifyListeners();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _timerSeconds++;
      notifyListeners();
    });
  }

  void pauseTimer() {
    _isTimerRunning = false;
    _timer?.cancel();
    notifyListeners();
  }

  Future<TaskModel?> stopAndSubmitTimer() async {
    _isTimerRunning = false;
    _timer?.cancel();

    if (_activeTask != null) {
      final updated = await _repo.completeTaskWithTimer(
        taskId: _activeTask!.taskId,
        elapsedSeconds: _timerSeconds,
      );
      _activeTask = null;
      _timerSeconds = 0;
      await loadTasks();
      return updated;
    }
    return null;
  }
}
