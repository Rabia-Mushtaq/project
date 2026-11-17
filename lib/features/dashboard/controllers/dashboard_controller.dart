import 'package:flutter/material.dart';
import '../../../core/utils/safe_notifier.dart';
import '../../../data/models/productivity_log_model.dart';
import '../../../data/models/recommendation_model.dart';
import '../../../data/models/stress_log_model.dart';
import '../../../data/models/task_model.dart';
import '../../../data/repositories/productivity_repository.dart';
import '../../../data/repositories/stress_repository.dart';
import '../../../data/repositories/task_repository.dart';
import '../../../data/services/api_service.dart';
import 'daily_plan_controller.dart';

class DashboardController extends ChangeNotifier with SafeNotifier {
  final StressRepository stressRepo;
  final ProductivityRepository prodRepo;
  final TaskRepository taskRepo;
  final ApiService _apiService;
  final DailyPlanController? dailyPlanController;

  DashboardController({
    required this.stressRepo,
    required this.prodRepo,
    required this.taskRepo,
    ApiService? apiService,
    this.dailyPlanController,
  }) : _apiService = apiService ?? ApiService() {
    refresh();
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _backendConnected = false;
  bool get backendConnected => _backendConnected;

  // Task & Productivity stats from backend SQLite
  int _totalTasks = 0;
  int get totalTasks => _totalTasks;

  int _completedTasks = 0;
  int get completedTasks => _completedTasks;

  int _pendingTasks = 0;
  int get pendingTasks => _pendingTasks;

  double _completionPercentage = 0.0;
  double get completionPercentage => _completionPercentage;

  String _productivityLabel = 'Low';
  String get productivityLabel => _productivityLabel;

  double _productivityScore = 0.0;
  double get productivityScore => _productivityScore;

  double _timeEfficiency = 0.0;
  double get timeEfficiency => _timeEfficiency;

  double _taskEfficiency = 0.0;
  double get taskEfficiency => _taskEfficiency;

  int _dailyTotalTasks = 0;
  int get dailyTotalTasks => _dailyTotalTasks;

  int _dailyCompletedTasks = 0;
  int get dailyCompletedTasks => _dailyCompletedTasks;

  Map<String, int> _statusDistribution = {};
  Map<String, int> get statusDistribution => _statusDistribution;

  Map<String, int> _priorityDistribution = {};
  Map<String, int> get priorityDistribution => _priorityDistribution;

  List<StressLogModel> _recentStress = [];
  List<StressLogModel> get recentStress => _recentStress;

  List<ProductivityLogModel> _recentProductivity = [];
  List<ProductivityLogModel> get recentProductivity => _recentProductivity;

  List<TaskModel> _todayTasks = [];
  List<TaskModel> get todayTasks => _todayTasks;

  RecommendationModel? _activeAlert;
  RecommendationModel? get activeAlert => _activeAlert;

  String get cognitiveState {
    if (_recentProductivity.isNotEmpty) {
      return _recentProductivity.first.predictedState;
    }
    return 'Calibrated Workload';
  }

  String get currentStressLabel {
    if (_recentStress.isNotEmpty) {
      return _recentStress.first.stressLabel;
    }
    return 'Moderate Stress';
  }

  double get currentStressIndex {
    if (_recentStress.isNotEmpty) {
      final label = _recentStress.first.stressLabel.toLowerCase();
      if (label.contains('low')) return 28.0;
      if (label.contains('high')) return 84.0;
      return 56.0;
    }
    return 52.0;
  }

  double get currentVelocity {
    if (_recentProductivity.isNotEmpty) {
      return _recentProductivity.first.velocityScore;
    }
    return 6.5;
  }

  int get focusMinutesTotal {
    int totalSec = 0;
    for (var t in _todayTasks) {
      totalSec += t.elapsedSeconds;
    }
    return totalSec ~/ 60;
  }

  int get completedTasksCount => _completedTasks;

  double get yerkesArousal {
    if (_recentProductivity.isNotEmpty) {
      return _recentProductivity.first.yerkesArousal;
    }
    return 0.50;
  }

  double get yerkesPerformance {
    if (_recentProductivity.isNotEmpty) {
      return _recentProductivity.first.yerkesPerformance;
    }
    return 0.92;
  }

  Future<void> refresh() async {
    _isLoading = true;
    safeNotifyListeners();

    // 1. Check backend API for live SQLite dashboard stats
    try {
      final backendStats = await _apiService.getDashboard();
      _backendConnected = true;
      _totalTasks = backendStats['total_tasks'] as int? ?? 0;
      _completedTasks = backendStats['completed_tasks'] as int? ?? 0;
      _pendingTasks = backendStats['pending_tasks'] as int? ?? 0;
      _completionPercentage = (backendStats['completion_percentage'] as num?)?.toDouble() ?? 0.0;
      _productivityLabel = (backendStats['productivity_label'] as String?) ?? 'Low';
      _productivityScore = (backendStats['productivity_score'] as num?)?.toDouble() ?? 0.0;
      _timeEfficiency = (backendStats['time_efficiency'] as num?)?.toDouble() ?? 0.0;
      _taskEfficiency = (backendStats['task_efficiency'] as num?)?.toDouble() ?? 0.0;
      _dailyTotalTasks = (backendStats['daily_total_tasks'] as num?)?.toInt() ?? 0;
      _dailyCompletedTasks = (backendStats['daily_completed_tasks'] as num?)?.toInt() ?? 0;
      _statusDistribution = Map<String, int>.from(backendStats['status_distribution'] as Map? ?? {});
      _priorityDistribution = Map<String, int>.from(backendStats['priority_distribution'] as Map? ?? {});
    } catch (_) {
      _backendConnected = false;
      // Fallback calculation from local tasks if backend is offline
      _todayTasks = await taskRepo.getTasks();
      _totalTasks = _todayTasks.length;
      _completedTasks = _todayTasks.where((t) => t.isCompleted).length;
      _pendingTasks = _todayTasks.where((t) => t.isPending).length;
      _completionPercentage = _totalTasks > 0 ? (_completedTasks / _totalTasks * 100.0) : 0.0;
    }

    _recentStress = await stressRepo.getStressLogs();
    _recentProductivity = await prodRepo.getProductivityLogs();
    _todayTasks = await taskRepo.getTasks();

    if (!_backendConnected) {
      _applyLocalProductivity(_todayTasks);
    }

    final recs = await prodRepo.getRecommendations(stressLevel: currentStressLabel);
    if (recs.isNotEmpty) {
      _activeAlert = recs.first;
    }

    final dailyPlan = dailyPlanController;
    if (dailyPlan != null && _dailyTotalTasks > 0) {
      await dailyPlan.recordProductivity(
        score: _productivityScore,
        label: _productivityLabel,
      );
    }

    _isLoading = false;
    safeNotifyListeners();
  }

  void _applyLocalProductivity(List<TaskModel> tasks) {
    final now = DateTime.now();

    bool isToday(DateTime? value) {
      if (value == null) return false;
      final local = value.toLocal();
      return local.year == now.year && local.month == now.month && local.day == now.day;
    }

    final dailyTasks = tasks
        .where((t) =>
            isToday(t.createdAt) ||
            isToday(t.dueDate) ||
            isToday(t.completedAt) ||
            isToday(t.endTime))
        .toList();
    final completedTasks = dailyTasks
        .where((t) =>
            t.isCompleted &&
            (isToday(t.completedAt) ||
                (t.completedAt == null && (isToday(t.endTime) || isToday(t.createdAt)))))
        .toList();

    final totalElapsed =
        dailyTasks.fold<int>(0, (sum, task) => sum + task.elapsedSeconds);
    final completedElapsed =
        completedTasks.fold<int>(0, (sum, task) => sum + task.elapsedSeconds);
    final taskEfficiency =
        dailyTasks.isEmpty ? 0.0 : completedTasks.length / dailyTasks.length;
    final timeEfficiency =
        totalElapsed > 0 ? completedElapsed / totalElapsed : 0.0;
    final score = dailyTasks.isEmpty
        ? 0.0
        : double.parse(
            (100.0 * (0.5 * timeEfficiency + 0.5 * taskEfficiency))
                .toStringAsFixed(1));

    String label;
    if (totalElapsed >= 6 * 60 * 60 && taskEfficiency < 0.5) {
      label = 'Burnout';
    } else if (score >= 60.0) {
      label = 'Optimal';
    } else {
      label = 'Low';
    }

    _dailyTotalTasks = dailyTasks.length;
    _dailyCompletedTasks = completedTasks.length;
    _timeEfficiency = double.parse((timeEfficiency * 100.0).toStringAsFixed(1));
    _taskEfficiency = double.parse((taskEfficiency * 100.0).toStringAsFixed(1));
    _productivityScore = score;
    _productivityLabel = label;
  }
}
