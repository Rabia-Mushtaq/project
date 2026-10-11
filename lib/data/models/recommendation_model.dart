enum RecommendationCategory { breathing, breakTime, mindfulness, taskStrategy }

class RecommendationModel {
  final String recId;
  final String title;
  final String description;
  final RecommendationCategory category;
  final int durationMinutes;
  final String triggerStressLevel; // 'High', 'Moderate', 'Low'
  final List<String> steps;
  final String actionLabel;

  const RecommendationModel({
    required this.recId,
    required this.title,
    required this.description,
    required this.category,
    required this.durationMinutes,
    required this.triggerStressLevel,
    required this.steps,
    required this.actionLabel,
  });

  Map<String, dynamic> toJson() => {
    'recId': recId,
    'title': title,
    'description': description,
    'category': category.name,
    'durationMinutes': durationMinutes,
    'triggerStressLevel': triggerStressLevel,
    'steps': steps,
    'actionLabel': actionLabel,
  };

  factory RecommendationModel.fromJson(Map<String, dynamic> json) => RecommendationModel(
    recId: json['recId'] as String,
    title: json['title'] as String,
    description: json['description'] as String,
    category: RecommendationCategory.values.firstWhere(
      (e) => e.name == json['category'],
      orElse: () => RecommendationCategory.breathing,
    ),
    durationMinutes: json['durationMinutes'] as int,
    triggerStressLevel: json['triggerStressLevel'] as String,
    steps: (json['steps'] as List<dynamic>).map((e) => e as String).toList(),
    actionLabel: json['actionLabel'] as String,
  );
}
