import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/utils/safe_notifier.dart';
import '../../../data/models/feedback_model.dart';
import '../../../data/repositories/feedback_repository.dart';

class ProfileController extends ChangeNotifier with SafeNotifier {
  final FeedbackRepository _feedbackRepo;
  static const _themeKey = 'cognivoice_theme_dark';

  ProfileController(this._feedbackRepo) {
    _loadTheme();
  }

  ThemeMode _themeMode = ThemeMode.light;
  ThemeMode get themeMode => _themeMode;

  bool get isDarkMode => _themeMode == ThemeMode.dark;

  Future<void> _loadTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isDark = prefs.getBool(_themeKey);
      if (isDark == null) return;
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
      safeNotifyListeners();
    } catch (_) {}
  }

  Future<void> toggleTheme(bool dark) async {
    _themeMode = dark ? ThemeMode.dark : ThemeMode.light;
    safeNotifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_themeKey, dark);
    } catch (_) {}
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
