class FeedbackModel {
  final String feedId;
  final int rating; // 1 to 5 stars
  final String description;
  final bool accuracyMatch; // did prediction match real feelings
  final String category;
  final DateTime createdAt;

  const FeedbackModel({
    required this.feedId,
    required this.rating,
    required this.description,
    required this.accuracyMatch,
    required this.category,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'feedId': feedId,
    'rating': rating,
    'description': description,
    'accuracyMatch': accuracyMatch,
    'category': category,
    'createdAt': createdAt.toIso8601String(),
  };

  factory FeedbackModel.fromJson(Map<String, dynamic> json) => FeedbackModel(
    feedId: json['feedId'] as String,
    rating: json['rating'] as int,
    description: json['description'] as String,
    accuracyMatch: json['accuracyMatch'] as bool,
    category: json['category'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}
