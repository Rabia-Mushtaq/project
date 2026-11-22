import 'package:intl/intl.dart';

class DailyMetric {
  final DateTime date;
  final String? stressLabel;
  final double? stressConfidence;
  final DateTime? stressRecordedAt;
  final double? productivityScore;
  final String? productivityLabel;
  final int? completedTasks;

  const DailyMetric({
    required this.date,
    this.stressLabel,
    this.stressConfidence,
    this.stressRecordedAt,
    this.productivityScore,
    this.productivityLabel,
    this.completedTasks,
  });

  String get dateKey => DateFormat('yyyy-MM-dd').format(date);

  double? get stressValue {
    final label = stressLabel?.toLowerCase().trim();
    if (label == null || label.isEmpty) return null;
    if (label.contains('low')) return 20;
    if (label.contains('high') || label.contains('burnout')) return 90;
    if (label.contains('moderate') || label.contains('medium')) return 55;
    return null;
  }

  DailyMetric copyWith({
    DateTime? date,
    String? stressLabel,
    double? stressConfidence,
    DateTime? stressRecordedAt,
    double? productivityScore,
    String? productivityLabel,
    int? completedTasks,
  }) {
    return DailyMetric(
      date: date ?? this.date,
      stressLabel: stressLabel ?? this.stressLabel,
      stressConfidence: stressConfidence ?? this.stressConfidence,
      stressRecordedAt: stressRecordedAt ?? this.stressRecordedAt,
      productivityScore: productivityScore ?? this.productivityScore,
      productivityLabel: productivityLabel ?? this.productivityLabel,
      completedTasks: completedTasks ?? this.completedTasks,
    );
  }

  Map<String, dynamic> toJson() => {
    'date': dateKey,
    'stress_label': stressLabel,
    'stress_confidence': stressConfidence,
    'stress_recorded_at': stressRecordedAt?.toIso8601String(),
    'productivity_score': productivityScore,
    'productivity_label': productivityLabel,
    'completed_tasks': completedTasks,
  };

  factory DailyMetric.fromJson(Map<String, dynamic> json) {
    final rawDate = json['date'] as String?;
    final parsedDate = rawDate == null
        ? DateTime.now()
        : DateTime.tryParse(rawDate) ?? DateTime.now();
    final rawStressTime = json['stress_recorded_at'] as String?;
    return DailyMetric(
      date: parsedDate,
      stressLabel: json['stress_label'] as String?,
      stressConfidence: (json['stress_confidence'] as num?)?.toDouble(),
      stressRecordedAt: rawStressTime == null
          ? null
          : DateTime.tryParse(rawStressTime),
      productivityScore: (json['productivity_score'] as num?)?.toDouble(),
      productivityLabel: json['productivity_label'] as String?,
      completedTasks: (json['completed_tasks'] as num?)?.toInt(),
    );
  }
}

class DailyPlanState {
  final String date;
  final bool stressChecked;
  final bool questionnaireDone;
  final bool planCreated;
  final int? questionnaireScore;
  final String? stressLabel;
  final double? stressConfidence;
  final List<String> taskIds;
  final List<DailyMetric> metrics;

  const DailyPlanState({
    required this.date,
    this.stressChecked = false,
    this.questionnaireDone = false,
    this.planCreated = false,
    this.questionnaireScore,
    this.stressLabel,
    this.stressConfidence,
    this.taskIds = const [],
    this.metrics = const [],
  });

  factory DailyPlanState.today() => DailyPlanState(date: _todayKey());

  DailyPlanState forDate(String targetDate) =>
      DailyPlanState(date: targetDate, metrics: metrics);

  DailyPlanState copyWith({
    String? date,
    bool? stressChecked,
    bool? questionnaireDone,
    bool? planCreated,
    int? questionnaireScore,
    String? stressLabel,
    double? stressConfidence,
    List<String>? taskIds,
    List<DailyMetric>? metrics,
  }) {
    return DailyPlanState(
      date: date ?? this.date,
      stressChecked: stressChecked ?? this.stressChecked,
      questionnaireDone: questionnaireDone ?? this.questionnaireDone,
      planCreated: planCreated ?? this.planCreated,
      questionnaireScore: questionnaireScore ?? this.questionnaireScore,
      stressLabel: stressLabel ?? this.stressLabel,
      stressConfidence: stressConfidence ?? this.stressConfidence,
      taskIds: taskIds ?? this.taskIds,
      metrics: metrics ?? this.metrics,
    );
  }

  Map<String, dynamic> toJson() => {
    'date': date,
    'stress_checked': stressChecked,
    'questionnaire_done': questionnaireDone,
    'plan_created': planCreated,
    'questionnaire_score': questionnaireScore,
    'stress_label': stressLabel,
    'stress_confidence': stressConfidence,
    'task_ids': taskIds,
    'metrics': metrics.map((metric) => metric.toJson()).toList(),
  };

  factory DailyPlanState.fromJson(Map<String, dynamic> json) {
    final metrics = (json['metrics'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(DailyMetric.fromJson)
        .toList();
    return DailyPlanState(
      date: (json['date'] as String?) ?? _todayKey(),
      stressChecked: json['stress_checked'] as bool? ?? false,
      questionnaireDone: json['questionnaire_done'] as bool? ?? false,
      planCreated: json['plan_created'] as bool? ?? false,
      questionnaireScore: (json['questionnaire_score'] as num?)?.toInt(),
      stressLabel: json['stress_label'] as String?,
      stressConfidence: (json['stress_confidence'] as num?)?.toDouble(),
      taskIds: (json['task_ids'] as List<dynamic>? ?? [])
          .map((value) => value.toString())
          .toList(),
      metrics: metrics,
    );
  }

  static String _todayKey() {
    final now = DateTime.now();
    return DateFormat('yyyy-MM-dd').format(now);
  }
}
