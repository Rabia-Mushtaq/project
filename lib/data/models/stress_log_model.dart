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
  };

  factory StressLogModel.fromJson(Map<String, dynamic> json) => StressLogModel(
    stressId: json['stressId'] as String,
    stressLabel: json['stressLabel'] as String,
    confidenceScore: (json['confidenceScore'] as num).toDouble(),
    jitterVal: (json['jitterVal'] as num).toDouble(),
    shimmerVal: (json['shimmerVal'] as num).toDouble(),
    pitchF0: (json['pitchF0'] as num).toDouble(),
    transcript: json['transcript'] as String,
    pss4Score: json['pss4Score'] as int?,
    taskId: json['taskId'] as String?,
    taskTitle: json['taskTitle'] as String?,
    dateTime: DateTime.parse(json['dateTime'] as String),
  );
}
