import 'package:intl/intl.dart';

class DailyMetric {
  final DateTime date;
  final String? stressLabel;
  final double? stressConfidence;
  final double? productivityScore;
  final String? productivityLabel;

  const DailyMetric({
    required this.date,
    this.stressLabel,
    this.stressConfidence,
    this.productivityScore,
    this.productivityLabel,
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
    double? productivityScore,
    String? productivityLabel,
  }) {
    return DailyMetric(
      date: date ?? this.date,
      stressLabel: stressLabel ?? this.stressLabel,
      stressConfidence: stressConfidence ?? this.stressConfidence,
      productivityScore: productivityScore ?? this.productivityScore,
      productivityLabel: productivityLabel ?? this.productivityLabel,
    );
  }

  Map<String, dynamic> toJson() => {
        'date': dateKey,
        'stress_label': stressLabel,
        'stress_confidence': stressConfidence,
        'productivity_score': productivityScore,
        'productivity_label': productivityLabel,
      };

  factory DailyMetric.fromJson(Map<String, dynamic> json) {
    final rawDate = json['date'] as String?;
    final parsedDate = rawDate == null
        ? DateTime.now()
        : DateTime.tryParse(rawDate) ?? DateTime.now();
    return DailyMetric(
      date: parsedDate,
      stressLabel: json['stress_label'] as String?,
      stressConfidence: (json['stress_confidence'] as num?)?.toDouble(),
      productivityScore: (json['productivity_score'] as num?)?.toDouble(),
      productivityLabel: json['productivity_label'] as String?,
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

  DailyPlanState forDate(String targetDate) => DailyPlanState(
        date: targetDate,
        metrics: metrics,
      );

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
