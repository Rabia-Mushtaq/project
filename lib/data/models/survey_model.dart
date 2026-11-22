class SurveyModel {
  final String surveyId;
  final List<int> answers; // 4 items (0 to 4)
  final int totalScore; // 0 to 16
  final String interpretedLevel; // Low (0-5), Moderate (6-10), High (11-16)
  final DateTime createdAt;

  const SurveyModel({
    required this.surveyId,
    required this.answers,
    required this.totalScore,
    required this.interpretedLevel,
    required this.createdAt,
  });

  static const int maxScore = 16;
  static const Set<int> reverseScoredQuestionIndexes = {1, 2};

  static int scoreAnswer(int questionIndex, int answer) {
    final normalizedAnswer = answer < 0
        ? 0
        : answer > 4
        ? 4
        : answer;
    return reverseScoredQuestionIndexes.contains(questionIndex)
        ? 4 - normalizedAnswer
        : normalizedAnswer;
  }

  static List<int> scoreAnswers(List<int> answers) {
    return List<int>.generate(
      answers.length,
      (index) => scoreAnswer(index, answers[index]),
    );
  }

  static int calculateTotalScore(List<int> answers) {
    return scoreAnswers(answers).fold(0, (sum, value) => sum + value);
  }

  static double calculatePercentage(int score) {
    return (score / maxScore) * 100.0;
  }

  static String calculateInterpretation(int score) {
    if (score <= 5) return 'Low Stress';
    if (score <= 10) return 'Moderate Stress';
    return 'High Stress';
  }

  SurveyModel copyWith({
    String? surveyId,
    List<int>? answers,
    int? totalScore,
    String? interpretedLevel,
    DateTime? createdAt,
  }) {
    return SurveyModel(
      surveyId: surveyId ?? this.surveyId,
      answers: answers ?? this.answers,
      totalScore: totalScore ?? this.totalScore,
      interpretedLevel: interpretedLevel ?? this.interpretedLevel,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'surveyId': surveyId,
    'answers': answers,
    'totalScore': totalScore,
    'interpretedLevel': interpretedLevel,
    'createdAt': createdAt.toIso8601String(),
  };

  factory SurveyModel.fromJson(Map<String, dynamic> json) => SurveyModel(
    surveyId: json['surveyId'] as String,
    answers: (json['answers'] as List<dynamic>).map((e) => e as int).toList(),
    totalScore: json['totalScore'] as int,
    interpretedLevel: json['interpretedLevel'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}
