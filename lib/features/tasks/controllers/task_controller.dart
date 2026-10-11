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

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  TaskDifficulty? _difficultyFilter;
  TaskDifficulty? get difficultyFilter => _difficultyFilter;

  TaskStatus? _statusFilter;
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
      difficulty: _difficultyFilter,
      status: _statusFilter,
    );

    _isLoading = false;
    notifyListeners();
  }

  void setSearchQuery(String q) {
    _searchQuery = q;
    loadTasks();
  }

  void setDifficultyFilter(TaskDifficulty? d) {
    _difficultyFilter = d;
    loadTasks();
  }

  void setStatusFilter(TaskStatus? s) {
    _statusFilter = s;
    loadTasks();
  }

  Future<void> addTask({
    required String title,
    required String description,
    required TaskDifficulty difficulty,
  }) async {
    await _repo.addTask(
      title: title,
      description: description,
      difficulty: difficulty,
    );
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
