import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/utils/safe_notifier.dart';
import '../../../data/models/task_model.dart';
import '../../../data/repositories/task_repository.dart';

class TaskController extends ChangeNotifier with SafeNotifier {
  final TaskRepository _repo;

  TaskController(this._repo);

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  List<TaskModel> _tasks = [];
  List<TaskModel> get tasks => _tasks;

  List<TaskModel> get pendingTasks => _tasks.where((t) => t.isPending).toList();
  List<TaskModel> get todayPendingTasks {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return _tasks
        .where((task) => task.isPending && task.isDueOn(today))
        .toList();
  }

  List<TaskModel> get previousAndTodayPendingTasks {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return _tasks.where((task) {
      if (!task.isPending || task.dueDate == null) return false;
      final due = task.dueDate!.toLocal();
      final dueDay = DateTime(due.year, due.month, due.day);
      return !dueDay.isAfter(today);
    }).toList();
  }

  List<TaskModel> get completedTasks =>
      _tasks.where((t) => t.isCompleted).toList();

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  String _priorityFilter = 'All'; // All, Low, Medium, High
  String get priorityFilter => _priorityFilter;

  TaskStatus?
  _statusFilter; // null means All, TaskStatus.todo, TaskStatus.completed
  TaskStatus? get statusFilter => _statusFilter;

  // Focus Timer state
  TaskModel? _activeTask;
  TaskModel? get activeTask => _activeTask;

  int _timerSeconds = 0;
  int get timerSeconds => _timerSeconds;

  bool _isTimerRunning = false;
  bool get isTimerRunning => _isTimerRunning;

  Timer? _timer;
  DateTime? _segmentStart;
  int _baseElapsed = 0;

  Future<void> loadTasks() async {
    _isLoading = true;
    safeNotifyListeners();

    _tasks = await _repo.getTasks(
      query: _searchQuery,
      priority: _priorityFilter == 'All' ? null : _priorityFilter,
      status: _statusFilter,
    );

    // Keep the active timer in sync with the refreshed task list.
    final activeId = _activeTask?.taskId;
    if (activeId != null) {
      for (final task in _tasks) {
        if (task.taskId == activeId) {
          _activeTask = task;
          break;
        }
      }
    }

    _isLoading = false;
    safeNotifyListeners();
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

  Future<TaskModel> addTask({
    required String title,
    required String description,
    required String priority,
    DateTime? dueDate,
    int? estimatedMinutes,
  }) async {
    TaskDifficulty diff = TaskDifficulty.medium;
    if (priority.toLowerCase() == 'low' || priority.toLowerCase() == 'easy') {
      diff = TaskDifficulty.low;
    }
    if (priority.toLowerCase() == 'high' || priority.toLowerCase() == 'hard') {
      diff = TaskDifficulty.high;
    }

    final created = await _repo.addTask(
      title: title,
      description: description,
      difficulty: diff,
      priority: priority,
      dueDate: dueDate,
      estimatedMinutes: estimatedMinutes,
    );
    await loadTasks();
    return created;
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
    if (_activeTask?.taskId == task.taskId && _isTimerRunning) {
      _activeTask = task;
      safeNotifyListeners();
      return;
    }

    // Save and pause any other running task before switching focus.
    final previous = _activeTask;
    if (previous != null && previous.taskId != task.taskId && _isTimerRunning) {
      final total = _elapsedWithSegment();
      final paused = previous.copyWith(
        elapsedSeconds: total,
        clearTimerStartedAt: true,
        velocityScore: _repo.velocityFor(previous, total),
      );
      _replaceLocal(paused);
      unawaited(_repo.saveTimerState(paused, complete: false));
    }

    _timer?.cancel();
    _activeTask = task;
    _baseElapsed = task.elapsedSeconds;
    _timerSeconds = task.elapsedSecondsAt(DateTime.now());

    if (task.timerStartedAt != null) {
      _segmentStart = task.timerStartedAt;
      _isTimerRunning = true;
      _startTicking();
    } else {
      _segmentStart = null;
      _isTimerRunning = false;
    }

    safeNotifyListeners();
  }

  void _startTicking() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_segmentStart != null) {
        _timerSeconds = _elapsedWithSegment();
      }
      safeNotifyListeners();
    });
  }

  int _elapsedWithSegment() {
    if (_segmentStart == null) return _baseElapsed;
    final running = DateTime.now()
        .toUtc()
        .difference(_segmentStart!.toUtc())
        .inSeconds;
    return _baseElapsed + (running > 0 ? running : 0);
  }

  void _replaceLocal(TaskModel task) {
    final index = _tasks.indexWhere((t) => t.taskId == task.taskId);
    if (index != -1) {
      _tasks[index] = task;
    } else {
      _tasks.insert(0, task);
    }
  }

  Future<void> startTimer() async {
    if (_isTimerRunning || _activeTask == null) return;

    final now = DateTime.now().toUtc();
    _segmentStart = now;
    _isTimerRunning = true;
    _timerSeconds = _baseElapsed;
    _startTicking();

    final updated = _activeTask!.copyWith(
      timerStartedAt: now,
      elapsedSeconds: _baseElapsed,
    );
    _activeTask = updated;
    _replaceLocal(updated);
    safeNotifyListeners();

    await _repo.saveTimerState(updated, complete: false);
  }

  Future<void> pauseTimer() async {
    if (!_isTimerRunning || _activeTask == null) return;

    _timer?.cancel();
    final total = _elapsedWithSegment();
    _segmentStart = null;
    _isTimerRunning = false;
    _baseElapsed = total;
    _timerSeconds = total;

    final updated = _activeTask!.copyWith(
      elapsedSeconds: total,
      clearTimerStartedAt: true,
      velocityScore: _repo.velocityFor(_activeTask!, total),
    );
    _activeTask = updated;
    _replaceLocal(updated);
    safeNotifyListeners();

    await _repo.saveTimerState(updated, complete: false);
  }

  Future<TaskModel?> stopTimer({required bool markComplete}) async {
    if (_activeTask == null) return null;

    _timer?.cancel();
    final total = _elapsedWithSegment();
    _segmentStart = null;
    _isTimerRunning = false;
    _baseElapsed = total;
    _timerSeconds = total;

    final current = _activeTask!;
    final updated = current.copyWith(
      elapsedSeconds: total,
      clearTimerStartedAt: true,
      velocityScore: _repo.velocityFor(current, total),
      status: markComplete ? TaskStatus.completed : current.status,
      endTime: markComplete ? DateTime.now() : current.endTime,
    );

    final saved = await _repo.saveTimerState(updated, complete: markComplete);
    _activeTask = saved;
    _baseElapsed = saved.elapsedSeconds;
    _timerSeconds = saved.elapsedSeconds;
    safeNotifyListeners();

    await loadTasks();
    return saved;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
