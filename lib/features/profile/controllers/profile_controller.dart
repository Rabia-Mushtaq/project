import 'package:flutter/material.dart';
import '../../../core/utils/safe_notifier.dart';
import '../../../data/models/feedback_model.dart';
import '../../../data/repositories/feedback_repository.dart';

class ProfileController extends ChangeNotifier with SafeNotifier {
  final FeedbackRepository _feedbackRepo;

  ProfileController(this._feedbackRepo);

  ThemeMode _themeMode = ThemeMode.light;
  ThemeMode get themeMode => _themeMode;

  bool get isDarkMode => _themeMode == ThemeMode.dark;

  void toggleTheme(bool dark) {
    _themeMode = dark ? ThemeMode.dark : ThemeMode.light;
    safeNotifyListeners();
  }

  bool _isSubmittingFeedback = false;
  bool get isSubmittingFeedback => _isSubmittingFeedback;

  List<FeedbackModel> _feedbacks = [];
  List<FeedbackModel> get feedbacks => _feedbacks;

  Future<void> loadFeedbacks() async {
    _feedbacks = await _feedbackRepo.getFeedbacks();
    safeNotifyListeners();
  }

  Future<bool> submitFeedback({
    required int rating,
    required String description,
    required bool accuracyMatch,
    required String category,
  }) async {
    _isSubmittingFeedback = true;
    safeNotifyListeners();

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
      safeNotifyListeners();
      return false;
    }
  }
}
