class FeedbackModel {
  final String feedId;
  final int rating; // 1 to 5 stars
  final String description;
  final bool accuracyMatch; // did prediction match real feelings
  final String category;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;

  const FeedbackModel({
    required this.feedId,
    required this.rating,
    required this.description,
    required this.accuracyMatch,
    required this.category,
    required this.createdAt,
    this.updatedAt,
    this.deletedAt,
  });

  Map<String, dynamic> toJson() => {
    'feedId': feedId,
    'rating': rating,
    'description': description,
    'accuracyMatch': accuracyMatch,
    'category': category,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
    'deletedAt': deletedAt?.toIso8601String(),
  };

  factory FeedbackModel.fromJson(Map<String, dynamic> json) => FeedbackModel(
    feedId: (json['feedId'] ?? json['feed_id']) as String,
    rating: json['rating'] as int,
    description: (json['description'] ?? '') as String,
    accuracyMatch: (json['accuracyMatch'] ?? json['accuracy_match'] ?? false) as bool,
    category: (json['category'] ?? 'General') as String,
    createdAt: DateTime.parse((json['createdAt'] ?? json['created_at']) as String),
    updatedAt: (json['updatedAt'] ?? json['updated_at']) != null ? DateTime.tryParse((json['updatedAt'] ?? json['updated_at']) as String) : null,
    deletedAt: (json['deletedAt'] ?? json['deleted_at']) != null ? DateTime.tryParse((json['deletedAt'] ?? json['deleted_at']) as String) : null,
  );
}
