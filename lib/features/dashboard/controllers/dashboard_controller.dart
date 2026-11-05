import 'package:flutter/material.dart';
import '../../../data/models/productivity_log_model.dart';
import '../../../data/models/recommendation_model.dart';
import '../../../data/models/stress_log_model.dart';
import '../../../data/models/task_model.dart';
import '../../../data/repositories/productivity_repository.dart';
import '../../../data/repositories/stress_repository.dart';
import '../../../data/repositories/task_repository.dart';
import '../../../data/services/api_service.dart';

class DashboardController extends ChangeNotifier {
  final StressRepository stressRepo;
  final ProductivityRepository prodRepo;
  final TaskRepository taskRepo;
  final ApiService _apiService;

  DashboardController({
    required this.stressRepo,
    required this.prodRepo,
    required this.taskRepo,
    ApiService? apiService,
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

  String _productivityLabel = 'Formula Pending (Awaiting User Formula)';
  String get productivityLabel => _productivityLabel;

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
    notifyListeners();

    // 1. Check backend API for live SQLite dashboard stats
    try {
      final backendStats = await _apiService.getDashboard();
      _backendConnected = true;
      _totalTasks = backendStats['total_tasks'] as int? ?? 0;
      _completedTasks = backendStats['completed_tasks'] as int? ?? 0;
      _pendingTasks = backendStats['pending_tasks'] as int? ?? 0;
      _completionPercentage = (backendStats['completion_percentage'] as num?)?.toDouble() ?? 0.0;
      _productivityLabel = (backendStats['productivity_label'] as String?) ?? 'Formula Pending (Awaiting User Formula)';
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
      _productivityLabel = 'Formula Pending (Awaiting User Formula)';
    }

    _recentStress = await stressRepo.getStressLogs();
    _recentProductivity = await prodRepo.getProductivityLogs();
    _todayTasks = await taskRepo.getTasks();

    final recs = await prodRepo.getRecommendations(stressLevel: currentStressLabel);
    if (recs.isNotEmpty) {
      _activeAlert = recs.first;
    }

    _isLoading = false;
    notifyListeners();
  }
}
