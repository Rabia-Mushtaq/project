import 'package:flutter/material.dart';

import '../../../core/utils/safe_notifier.dart';
import '../../../data/models/daily_plan_model.dart';
import '../../../data/models/task_model.dart';
import '../../../data/repositories/daily_plan_repository.dart';
import '../../tasks/controllers/task_controller.dart';

class DailyPlanController extends ChangeNotifier with SafeNotifier {
  final DailyPlanRepository _repo;
  final TaskController _taskController;

  DailyPlanState _state = DailyPlanState.today();
  bool _isLoading = true;

  DailyPlanController(this._repo, this._taskController) {
    _taskController.addListener(_onTasksChanged);
    load();
  }

  bool get isLoading => _isLoading;

  DailyPlanState get state => _state;

  bool get stressChecked => _state.stressChecked;

  bool get questionnaireDone => _state.questionnaireDone;

  bool get planCreated => _state.planCreated;

  bool get setupComplete =>
      _state.stressChecked && _state.questionnaireDone && _state.planCreated;

  int get completedStepCount {
    var count = 0;
    if (_state.stressChecked) count++;
    if (_state.questionnaireDone) count++;
    if (_state.planCreated) count++;
    return count;
  }

  String? get stressLabel => _state.stressLabel;

  double? get stressConfidence => _state.stressConfidence;

  String get displayStressLabel {
    final value = _state.stressLabel?.trim();
    return value == null || value.isEmpty ? '---' : value;
  }

  String get displayStressConfidence {
    final value = _state.stressConfidence;
    return value == null ? '---' : '${value.toStringAsFixed(1)}%';
  }

  List<String> get taskIds => List<String>.from(_state.taskIds);

  List<TaskModel> get plannedTasks {
    final byId = <String, TaskModel>{
      for (final task in _taskController.tasks) task.taskId: task,
    };
    return _state.taskIds.map((id) => byId[id]).whereType<TaskModel>().toList();
  }

  List<TaskModel> get availableTasks {
    final selected = _state.taskIds.toSet();
    return _taskController.previousAndTodayPendingTasks
        .where((task) => !selected.contains(task.taskId))
        .toList();
  }

  List<DailyMetric> get metrics {
    final values = List<DailyMetric>.from(_state.metrics);
    values.sort((a, b) => a.date.compareTo(b.date));
    return values;
  }

  List<DailyMetric> get weeklyMetrics {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = today.subtract(const Duration(days: 6));
    return metrics.where((metric) {
      final date = DateTime(metric.date.year, metric.date.month, metric.date.day);
      return !date.isBefore(start) && !date.isAfter(today);
    }).toList();
  }

  List<DailyMetric> get monthlyMetrics {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month);
    return metrics.where((metric) {
      return !metric.date.isBefore(start) && !metric.date.isAfter(now);
    }).toList();
  }

  List<DateTime> get weeklyDates {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return List.generate(
      7,
      (index) => today.subtract(Duration(days: 6 - index)),
    );
  }

  List<DateTime> get monthlyDates {
    final now = DateTime.now();
    final dayCount = DateTime(now.year, now.month + 1, 0).day;
    return List.generate(
      dayCount,
      (index) => DateTime(now.year, now.month, index + 1),
    ).where((date) => !date.isAfter(now)).toList();
  }

  Future<void> load() async {
    _state = await _repo.load();
    _isLoading = false;
    safeNotifyListeners();
  }

  Future<void> markStressChecked({
    required String label,
    required double confidence,
  }) async {
    final trimmed = label.trim();
    if (trimmed.isEmpty) return;

    final recordedAt = DateTime.now();
    final metrics = _upsertMetric((existing) {
      final metric = existing ?? DailyMetric(date: recordedAt);
      return metric.copyWith(
        stressLabel: trimmed,
        stressConfidence: confidence.clamp(0.0, 100.0),
        stressRecordedAt: recordedAt,
      );
    });

    await _persist(
      _state.copyWith(
        stressChecked: true,
        stressLabel: trimmed,
        stressConfidence: confidence.clamp(0.0, 100.0),
        metrics: metrics,
      ),
    );
  }

  Future<void> markQuestionnaireDone({int? score}) async {
    await _persist(
      _state.copyWith(
        questionnaireDone: true,
        questionnaireScore: score ?? _state.questionnaireScore,
      ),
    );
  }

  Future<void> savePlan(List<String> taskIds) async {
    final ids = taskIds.where((id) => id.trim().isNotEmpty).toList();
    await _persist(
      _state.copyWith(
        taskIds: ids,
        planCreated: ids.isNotEmpty || _state.planCreated,
      ),
    );
  }

  Future<void> addTaskToPlan(String taskId) async {
    if (taskId.isEmpty || _state.taskIds.contains(taskId)) return;
    await savePlan([..._state.taskIds, taskId]);
  }

  Future<void> removeTaskFromPlan(String taskId) async {
    if (!_state.taskIds.contains(taskId)) return;
    await savePlan(_state.taskIds.where((id) => id != taskId).toList());
  }

  Future<void> recordProductivity({
    required double score,
    required String label,
    int? completedTasks,
  }) async {
    final existingIndex = _state.metrics.indexWhere(
      (metric) => metric.dateKey == _state.date,
    );
    final existing = existingIndex == -1 ? null : _state.metrics[existingIndex];
    final nextCompletedTasks = completedTasks ?? existing?.completedTasks;
    if (existing?.productivityScore == score &&
        existing?.productivityLabel == label &&
        existing?.completedTasks == nextCompletedTasks) {
      return;
    }

    final metrics = _upsertMetric((metric) {
      final current = metric ?? DailyMetric(date: DateTime.now());
      return current.copyWith(
        productivityScore: score,
        productivityLabel: label,
        completedTasks: nextCompletedTasks,
      );
    });
    await _persist(_state.copyWith(metrics: metrics));
  }

  List<DailyMetric> _upsertMetric(DailyMetric Function(DailyMetric?) build) {
    final updated = List<DailyMetric>.from(_state.metrics);
    final index = updated.indexWhere((metric) => metric.dateKey == _state.date);
    if (index == -1) {
      updated.add(build(null));
    } else {
      updated[index] = build(updated[index]);
    }
    updated.sort((a, b) => a.date.compareTo(b.date));
    if (updated.length > 31) {
      updated.removeRange(0, updated.length - 31);
    }
    return updated;
  }

  Future<void> _persist(DailyPlanState next) async {
    _state = next;
    safeNotifyListeners();
    final saved = await _repo.save(next);
    if (!isDisposed) {
      _state = saved;
      safeNotifyListeners();
    }
  }

  void _onTasksChanged() {
    safeNotifyListeners();
  }

  @override
  void dispose() {
    _taskController.removeListener(_onTasksChanged);
    super.dispose();
  }
}
