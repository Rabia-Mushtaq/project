import 'package:flutter/material.dart';
import '../../../data/models/feedback_model.dart';
import '../../../data/repositories/feedback_repository.dart';

class ProfileController extends ChangeNotifier {
  final FeedbackRepository _feedbackRepo;

  ProfileController(this._feedbackRepo);

  ThemeMode _themeMode = ThemeMode.dark;
  ThemeMode get themeMode => _themeMode;

  bool get isDarkMode => _themeMode == ThemeMode.dark;

  void toggleTheme(bool dark) {
    _themeMode = dark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  bool _isSubmittingFeedback = false;
  bool get isSubmittingFeedback => _isSubmittingFeedback;

  List<FeedbackModel> _feedbacks = [];
  List<FeedbackModel> get feedbacks => _feedbacks;

  Future<void> loadFeedbacks() async {
    _feedbacks = await _feedbackRepo.getFeedbacks();
    notifyListeners();
  }

  Future<bool> submitFeedback({
    required int rating,
    required String description,
    required bool accuracyMatch,
    required String category,
  }) async {
    _isSubmittingFeedback = true;
    notifyListeners();

    try {
      await _feedbackRepo.submitFeedback(
        rating: rating,
        description: description,
        accuracyMatch: accuracyMatch,
        category: category,
      );
      _isSubmittingFeedback = false;
      await loadFeedbacks();
      return true;
    } catch (_) {
      _isSubmittingFeedback = false;
      notifyListeners();
      return false;
    }
  }
}
