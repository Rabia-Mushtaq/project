import '../models/feedback_model.dart';

class FeedbackRepository {
  final List<FeedbackModel> _feedbacks = [
    FeedbackModel(
      feedId: 'fb_001',
      rating: 5,
      description: 'Accurately detected vocal tension when I was rushing between classes.',
      accuracyMatch: true,
      category: 'Prediction Accuracy',
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
    ),
    FeedbackModel(
      feedId: 'fb_002',
      rating: 4,
      description: 'The 4-7-8 breathing circle animation was very calming and effective.',
      accuracyMatch: true,
      category: 'Coping Interventions',
      createdAt: DateTime.now().subtract(const Duration(days: 4)),
    ),
  ];

  Future<List<FeedbackModel>> getFeedbacks() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return List<FeedbackModel>.from(_feedbacks);
  }

  Future<FeedbackModel> submitFeedback({
    required int rating,
    required String description,
    required bool accuracyMatch,
    required String category,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final newFb = FeedbackModel(
      feedId: 'fb_${DateTime.now().millisecondsSinceEpoch}',
      rating: rating,
      description: description,
      accuracyMatch: accuracyMatch,
      category: category,
      createdAt: DateTime.now(),
    );
    _feedbacks.insert(0, newFb);
    return newFb;
  }
}
