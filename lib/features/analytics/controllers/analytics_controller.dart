import 'package:flutter/material.dart';
import '../../../core/utils/safe_notifier.dart';
import '../../../data/models/productivity_log_model.dart';
import '../../../data/models/stress_log_model.dart';
import '../../../data/repositories/productivity_repository.dart';
import '../../../data/repositories/stress_repository.dart';

class AnalyticsController extends ChangeNotifier with SafeNotifier {
  final StressRepository stressRepo;
  final ProductivityRepository prodRepo;

  AnalyticsController({
    required this.stressRepo,
    required this.prodRepo,
  }) {
    loadData();
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  List<StressLogModel> _stressLogs = [];
  List<StressLogModel> get stressLogs => _stressLogs;

  List<ProductivityLogModel> _productivityLogs = [];
  List<ProductivityLogModel> get productivityLogs => _productivityLogs;

  ProductivityLogModel? get latestProductivity =>
      _productivityLogs.isNotEmpty ? _productivityLogs.first : null;

  double get averageVelocity {
    if (_productivityLogs.isEmpty) return 6.0;
    final sum = _productivityLogs.fold(0.0, (acc, item) => acc + item.velocityScore);
    return sum / _productivityLogs.length;
  }

  Map<String, double> get stateDistribution {
    if (_productivityLogs.isEmpty) {
      return {'Flow State': 0.6, 'Optimal': 0.2, 'Burnout': 0.1, 'Under-arousal': 0.1};
    }
    final counts = <String, int>{};
    for (var l in _productivityLogs) {
      counts[l.predictedState] = (counts[l.predictedState] ?? 0) + 1;
    }
    final total = _productivityLogs.length;
    return counts.map((k, v) => MapEntry(k, v / total));
  }

  Future<void> loadData() async {
    _isLoading = true;
    safeNotifyListeners();

    _stressLogs = await stressRepo.getStressLogs();
    _productivityLogs = await prodRepo.getProductivityLogs();

    _isLoading = false;
    safeNotifyListeners();
  }
}
