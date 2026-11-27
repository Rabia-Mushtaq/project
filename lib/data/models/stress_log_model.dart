class StressLogModel {
  final String stressId;
  final String stressLabel; // 'Low', 'Moderate', 'High'
  final double confidenceScore; // 0.0 to 1.0
  final double jitterVal;
  final double shimmerVal;
  final double pitchF0;
  final String transcript;
  final int? pss4Score;
  final String? taskId;
  final String? taskTitle;
  final DateTime dateTime;
  final String? modelName;
  final double? audioDurationSeconds;
  final String? textStressLabel;
  final double? textConfidenceScore;
  final String? textModelName;
  final DateTime? updatedAt;
  final DateTime? deletedAt;

  const StressLogModel({
    required this.stressId,
    required this.stressLabel,
    required this.confidenceScore,
    required this.jitterVal,
    required this.shimmerVal,
    required this.pitchF0,
    required this.transcript,
    this.pss4Score,
    this.taskId,
    this.taskTitle,
    required this.dateTime,
    this.modelName,
    this.audioDurationSeconds,
    this.textStressLabel,
    this.textConfidenceScore,
    this.textModelName,
    this.updatedAt,
    this.deletedAt,
  });

  StressLogModel copyWith({
    String? stressId,
    String? stressLabel,
    double? confidenceScore,
    double? jitterVal,
    double? shimmerVal,
    double? pitchF0,
    String? transcript,
    int? pss4Score,
    String? taskId,
    String? taskTitle,
    DateTime? dateTime,
    String? modelName,
    double? audioDurationSeconds,
    String? textStressLabel,
    double? textConfidenceScore,
    String? textModelName,
    DateTime? updatedAt,
    DateTime? deletedAt,
  }) {
    return StressLogModel(
      stressId: stressId ?? this.stressId,
      stressLabel: stressLabel ?? this.stressLabel,
      confidenceScore: confidenceScore ?? this.confidenceScore,
      jitterVal: jitterVal ?? this.jitterVal,
      shimmerVal: shimmerVal ?? this.shimmerVal,
      pitchF0: pitchF0 ?? this.pitchF0,
      transcript: transcript ?? this.transcript,
      pss4Score: pss4Score ?? this.pss4Score,
      taskId: taskId ?? this.taskId,
      taskTitle: taskTitle ?? this.taskTitle,
      dateTime: dateTime ?? this.dateTime,
      modelName: modelName ?? this.modelName,
      audioDurationSeconds: audioDurationSeconds ?? this.audioDurationSeconds,
      textStressLabel: textStressLabel ?? this.textStressLabel,
      textConfidenceScore: textConfidenceScore ?? this.textConfidenceScore,
      textModelName: textModelName ?? this.textModelName,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'stressId': stressId,
    'stressLabel': stressLabel,
    'confidenceScore': confidenceScore,
    'jitterVal': jitterVal,
    'shimmerVal': shimmerVal,
    'pitchF0': pitchF0,
    'transcript': transcript,
    'pss4Score': pss4Score,
    'taskId': taskId,
    'taskTitle': taskTitle,
    'dateTime': dateTime.toIso8601String(),
    'modelName': modelName,
    'audioDurationSeconds': audioDurationSeconds,
    'textStressLabel': textStressLabel,
    'text_stress_label': textStressLabel,
    'textConfidenceScore': textConfidenceScore,
    'text_confidence_score': textConfidenceScore,
    'textModelName': textModelName,
    'text_model_name': textModelName,
    'updatedAt': updatedAt?.toIso8601String(),
    'deletedAt': deletedAt?.toIso8601String(),
  };

  factory StressLogModel.fromJson(Map<String, dynamic> json) {
    final rawTextConfidence = json['textConfidenceScore'] ?? json['text_confidence_score'];
    final parsedTextConfidence = rawTextConfidence == null ? null : (rawTextConfidence as num).toDouble();
    return StressLogModel(
      stressId: (json['stressId'] ?? json['stress_id']) as String,
      stressLabel: (json['stressLabel'] ?? json['stress_label']) as String,
      confidenceScore: ((json['confidenceScore'] ?? json['confidence_score']) as num).toDouble(),
      jitterVal: ((json['jitterVal'] ?? json['jitter_val'] ?? 0) as num).toDouble(),
      shimmerVal: ((json['shimmerVal'] ?? json['shimmer_val'] ?? 0) as num).toDouble(),
      pitchF0: ((json['pitchF0'] ?? json['pitch_f0'] ?? 0) as num).toDouble(),
      transcript: (json['transcript'] ?? '') as String,
      pss4Score: (json['pss4Score'] ?? json['pss4_score']) as int?,
      taskId: (json['taskId'] ?? json['task_id']) as String?,
      taskTitle: (json['taskTitle'] ?? json['task_title']) as String?,
      dateTime: DateTime.parse((json['dateTime'] ?? json['recorded_at']) as String),
      modelName: (json['modelName'] ?? json['model_name']) as String?,
      audioDurationSeconds: ((json['audioDurationSeconds'] ?? json['audio_duration_seconds']) as num?)?.toDouble(),
      textStressLabel: (json['textStressLabel'] ?? json['text_stress_label']) as String?,
      textConfidenceScore: parsedTextConfidence == null
          ? null
          : (parsedTextConfidence > 1.0 ? parsedTextConfidence / 100.0 : parsedTextConfidence),
      textModelName: (json['textModelName'] ?? json['text_model_name']) as String?,
      updatedAt: (json['updatedAt'] ?? json['updated_at']) != null ? DateTime.tryParse((json['updatedAt'] ?? json['updated_at']) as String) : null,
      deletedAt: (json['deletedAt'] ?? json['deleted_at']) != null ? DateTime.tryParse((json['deletedAt'] ?? json['deleted_at']) as String) : null,
    );
  }
}
