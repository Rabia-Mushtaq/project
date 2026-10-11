import '../mock/mock_productivity_data.dart';
import '../mock/mock_recommendations.dart';
import '../models/productivity_log_model.dart';
import '../models/recommendation_model.dart';

class ProductivityRepository {
  final List<ProductivityLogModel> _logs = List.from(mockProductivityLogs);
  final List<RecommendationModel> _recommendations = List.from(mockRecommendations);

  Future<List<ProductivityLogModel>> getProductivityLogs() async {
    await Future.delayed(const Duration(milliseconds: 250));
    return List<ProductivityLogModel>.from(_logs);
  }

  Future<List<RecommendationModel>> getRecommendations({String? stressLevel}) async {
    await Future.delayed(const Duration(milliseconds: 150));
    if (stressLevel != null && stressLevel.isNotEmpty) {
      return _recommendations.where((r) =>
        r.triggerStressLevel.toLowerCase() == stressLevel.toLowerCase(),
      ).toList();
    }
    return List<RecommendationModel>.from(_recommendations);
  }

  // Correlates vocal stress with task velocity along the Yerkes-Dodson Inverted-U Law
  Future<ProductivityLogModel> correlateAndLog({
    required double stressIndex, // 0.0 - 100.0
    required double taskVelocity, // 1.0 - 10.0
    String? taskId,
    String? taskTitle,
    String? stressId,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));

    // Arousal X coordinate: 0.0 (lethargy) to 1.0 (panic)
    final arousal = (stressIndex / 100.0).clamp(0.05, 0.95);

    // Yerkes-Dodson bell curve calculation: Y = 4 * X * (1 - X)
    final theoreticalPerformance = 4 * arousal * (1 - arousal);
    // Factor in velocity (scaled 0.1 to 1.0)
    final velocityWeight = (taskVelocity / 10.0).clamp(0.1, 1.0);
    final calculatedPerformance = ((theoreticalPerformance * 0.7) + (velocityWeight * 0.3)).clamp(0.1, 0.98);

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

    _logs.insert(0, newLog);
    return newLog;
  }
}
