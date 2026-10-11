import 'package:flutter/material.dart';
import '../../../data/models/productivity_log_model.dart';
import '../../../data/models/recommendation_model.dart';
import '../../../data/models/stress_log_model.dart';
import '../../../data/models/task_model.dart';
import '../../../data/repositories/productivity_repository.dart';
import '../../../data/repositories/stress_repository.dart';
import '../../../data/repositories/task_repository.dart';

class DashboardController extends ChangeNotifier {
  final StressRepository stressRepo;
  final ProductivityRepository prodRepo;
  final TaskRepository taskRepo;

  DashboardController({
    required this.stressRepo,
    required this.prodRepo,
    required this.taskRepo,
  }) {
    refresh();
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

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
    return 'Flow State';
  }

  String get currentStressLabel {
    if (_recentStress.isNotEmpty) {
      return _recentStress.first.stressLabel;
    }
    return 'Moderate';
  }

  double get currentStressIndex {
    if (_recentStress.isNotEmpty) {
      final label = _recentStress.first.stressLabel.toLowerCase();
      if (label == 'low') return 28.0;
      if (label == 'moderate') return 56.0;
      return 84.0;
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

  int get completedTasksCount {
    return _todayTasks.where((t) => t.status == TaskStatus.completed).length;
  }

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
