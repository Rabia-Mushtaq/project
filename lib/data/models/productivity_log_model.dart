class ProductivityLogModel {
  final String prodStateId;
  final String predictedState; // 'Flow State', 'Optimal Zone', 'Under-arousal', 'Burnout / Over-arousal'
  final double velocityScore; // tasks per hour or completed score
  final double correlationScore; // 0.0 to 1.0 mapping on Yerkes-Dodson curve
  final double yerkesArousal; // X coordinate on curve (0.0 to 1.0)
  final double yerkesPerformance; // Y coordinate on curve (0.0 to 1.0)
  final String? taskId;
  final String? taskTitle;
  final String? stressId;
  final DateTime createdAt;

  const ProductivityLogModel({
    required this.prodStateId,
    required this.predictedState,
    required this.velocityScore,
    required this.correlationScore,
    required this.yerkesArousal,
    required this.yerkesPerformance,
    this.taskId,
    this.taskTitle,
    this.stressId,
    required this.createdAt,
  });

  ProductivityLogModel copyWith({
    String? prodStateId,
    String? predictedState,
    double? velocityScore,
    double? correlationScore,
    double? yerkesArousal,
    double? yerkesPerformance,
    String? taskId,
    String? taskTitle,
    String? stressId,
    DateTime? createdAt,
  }) {
    return ProductivityLogModel(
      prodStateId: prodStateId ?? this.prodStateId,
      predictedState: predictedState ?? this.predictedState,
      velocityScore: velocityScore ?? this.velocityScore,
      correlationScore: correlationScore ?? this.correlationScore,
      yerkesArousal: yerkesArousal ?? this.yerkesArousal,
      yerkesPerformance: yerkesPerformance ?? this.yerkesPerformance,
      taskId: taskId ?? this.taskId,
      taskTitle: taskTitle ?? this.taskTitle,
      stressId: stressId ?? this.stressId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'prodStateId': prodStateId,
    'predictedState': predictedState,
    'velocityScore': velocityScore,
    'correlationScore': correlationScore,
    'yerkesArousal': yerkesArousal,
    'yerkesPerformance': yerkesPerformance,
    'taskId': taskId,
    'taskTitle': taskTitle,
    'stressId': stressId,
    'createdAt': createdAt.toIso8601String(),
  };

  factory ProductivityLogModel.fromJson(Map<String, dynamic> json) =>
      ProductivityLogModel(
        prodStateId: json['prodStateId'] as String,
        predictedState: json['predictedState'] as String,
        velocityScore: (json['velocityScore'] as num).toDouble(),
        correlationScore: (json['correlationScore'] as num).toDouble(),
        yerkesArousal: (json['yerkesArousal'] as num).toDouble(),
        yerkesPerformance: (json['yerkesPerformance'] as num).toDouble(),
        taskId: json['taskId'] as String?,
        taskTitle: json['taskTitle'] as String?,
        stressId: json['stressId'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}
