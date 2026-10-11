import '../models/productivity_log_model.dart';

final List<ProductivityLogModel> mockProductivityLogs = [
  ProductivityLogModel(
    prodStateId: 'prd_001',
    predictedState: 'Flow State',
    velocityScore: 7.2,
    correlationScore: 0.91,
    yerkesArousal: 0.52, // Center of curve (Optimal)
    yerkesPerformance: 0.94, // Peak performance
    taskId: 't_002',
    taskTitle: 'Extract Paralinguistic Audio Features',
    stressId: 'str_001',
    createdAt: DateTime.now().subtract(const Duration(hours: 2)),
  ),
  ProductivityLogModel(
    prodStateId: 'prd_002',
    predictedState: 'Optimal Zone',
    velocityScore: 6.5,
    correlationScore: 0.88,
    yerkesArousal: 0.45,
    yerkesPerformance: 0.86,
    taskId: 't_003',
    taskTitle: 'Calibrate PSS-4 Psychometric Survey',
    stressId: 'str_002',
    createdAt: DateTime.now().subtract(const Duration(hours: 6)),
  ),
  ProductivityLogModel(
    prodStateId: 'prd_003',
    predictedState: 'Burnout / Over-arousal',
    velocityScore: 3.1,
    correlationScore: 0.42,
    yerkesArousal: 0.88, // Right side of curve (Distress)
    yerkesPerformance: 0.35, // Dropping performance
    taskId: 't_002',
    taskTitle: 'Extract Paralinguistic Audio Features',
    stressId: 'str_003',
    createdAt: DateTime.now().subtract(const Duration(days: 1, hours: 3)),
  ),
  ProductivityLogModel(
    prodStateId: 'prd_004',
    predictedState: 'Flow State',
    velocityScore: 6.9,
    correlationScore: 0.89,
    yerkesArousal: 0.50,
    yerkesPerformance: 0.92,
    taskId: 't_006',
    taskTitle: 'Prepare Chapter 4 System Architecture Diagrams',
    stressId: 'str_004',
    createdAt: DateTime.now().subtract(const Duration(days: 1, hours: 8)),
  ),
  ProductivityLogModel(
    prodStateId: 'prd_005',
    predictedState: 'Under-arousal',
    velocityScore: 4.2,
    correlationScore: 0.65,
    yerkesArousal: 0.18, // Left side of curve (Inactive/Bored)
    yerkesPerformance: 0.48,
    stressId: 'str_005',
    createdAt: DateTime.now().subtract(const Duration(days: 2, hours: 4)),
  ),
  ProductivityLogModel(
    prodStateId: 'prd_006',
    predictedState: 'Optimal Zone',
    velocityScore: 6.0,
    correlationScore: 0.85,
    yerkesArousal: 0.42,
    yerkesPerformance: 0.84,
    taskId: 't_008',
    taskTitle: 'Implement Active Coping Breathing Guide',
    stressId: 'str_008',
    createdAt: DateTime.now().subtract(const Duration(days: 5, hours: 3)),
  ),
];
