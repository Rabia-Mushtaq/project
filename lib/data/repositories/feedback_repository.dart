import '../models/feedback_model.dart';
import '../services/api_service.dart';

class FeedbackRepository {
  final List<FeedbackModel> _feedbacks = [];
  final ApiService? _apiService;

  FeedbackRepository({ApiService? apiService}) : _apiService = apiService; // ignore: prefer_initializing_formals

  Future<List<FeedbackModel>> getFeedbacks() async {
    final api = _apiService;
    if (api != null) {
      try {
        final data = await api.getFeedback();
        _feedbacks
          ..clear()
          ..addAll(data.map(_fromApi));
      } catch (_) {}
    }
    return List<FeedbackModel>.from(_feedbacks);
  }

  Future<FeedbackModel> submitFeedback({
    required int rating,
    required String description,
    required bool accuracyMatch,
    required String category,
  }) async {
    final local = FeedbackModel(
      feedId: 'fb_${DateTime.now().millisecondsSinceEpoch}',
      rating: rating,
      description: description,
      accuracyMatch: accuracyMatch,
      category: category,
      createdAt: DateTime.now(),
    );
    final api = _apiService;
    if (api != null) {
      try {
        final saved = _fromApi(await api.createFeedback({
          'rating': rating,
          'description': description,
          'accuracy_match': accuracyMatch,
          'category': category,
        }));
        _feedbacks.insert(0, saved);
        return saved;
      } catch (_) {}
    }
    _feedbacks.insert(0, local);
    return local;
  }

  FeedbackModel _fromApi(Map<String, dynamic> json) => FeedbackModel(
        feedId: json['feed_id'] as String,
        rating: json['rating'] as int,
        description: json['description'] as String? ?? '',
        accuracyMatch: json['accuracy_match'] as bool? ?? false,
        category: json['category'] as String? ?? 'General',
        createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      );
}
