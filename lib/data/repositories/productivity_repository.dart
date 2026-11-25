import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../mock/mock_recommendations.dart';
import '../models/productivity_log_model.dart';
import '../models/recommendation_model.dart';

class ProductivityRepository {
  static const _logsKey = 'cognivoice_productivity_logs';
  final List<RecommendationModel> _recommendations = List.from(mockRecommendations);
  List<ProductivityLogModel>? _cache;

  Future<List<ProductivityLogModel>> getProductivityLogs() async {
    final logs = await _loadLogs();
    return List<ProductivityLogModel>.from(logs);
  }

  Future<List<RecommendationModel>> getRecommendations({String? stressLevel}) async {
    if (stressLevel != null && stressLevel.isNotEmpty) {
      return _recommendations
          .where((r) => r.triggerStressLevel.toLowerCase() == stressLevel.toLowerCase())
          .toList();
    }
    return List<RecommendationModel>.from(_recommendations);
  }

  Future<ProductivityLogModel> correlateAndLog({
    required double stressIndex,
    required double taskVelocity,
    String? taskId,
    String? taskTitle,
    String? stressId,
  }) async {
    final arousal = (stressIndex / 100.0).clamp(0.05, 0.95);
    final theoreticalPerformance = 4 * arousal * (1 - arousal);
    final velocityWeight = (taskVelocity / 10.0).clamp(0.1, 1.0);
    final calculatedPerformance =
        ((theoreticalPerformance * 0.7) + (velocityWeight * 0.3)).clamp(0.1, 0.98);

    String state;
    if (arousal < 0.35) {
      state = 'Under-arousal';
    } else if (arousal <= 0.65) {
      state = calculatedPerformance > 0.85 ? 'Flow State' : 'Optimal Zone';
    } else {
      state = 'Burnout / Over-arousal';
    }

    final newLog = ProductivityLogModel(
      prodStateId: 'prd_${DateTime.now().millisecondsSinceEpoch}',
      predictedState: state,
      velocityScore: taskVelocity,
      correlationScore: calculatedPerformance,
      yerkesArousal: arousal,
      yerkesPerformance: calculatedPerformance,
      taskId: taskId,
      taskTitle: taskTitle,
      stressId: stressId,
      createdAt: DateTime.now(),
    );

    final logs = await _loadLogs();
    logs.insert(0, newLog);
    await _saveLogs(logs);
    return newLog;
  }

  Future<List<ProductivityLogModel>> _loadLogs() async {
    if (_cache != null) return _cache!;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_logsKey);
      if (raw == null || raw.isEmpty) {
        _cache = <ProductivityLogModel>[];
        return _cache!;
      }
      final decoded = jsonDecode(raw) as List<dynamic>;
      _cache = decoded
          .whereType<Map>()
          .map((e) => ProductivityLogModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      _cache = <ProductivityLogModel>[];
    }
    return _cache!;
  }

  Future<void> _saveLogs(List<ProductivityLogModel> logs) async {
    _cache = logs;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _logsKey,
        jsonEncode(logs.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }
}
