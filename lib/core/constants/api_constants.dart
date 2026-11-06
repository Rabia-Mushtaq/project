import 'package:flutter/foundation.dart';

class ApiConstants {
  // Use 10.0.2.2 for Android emulator, localhost for Windows/web/macOS
  static String get defaultBaseUrl {
    if (kIsWeb) return 'http://localhost:8000';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'http://10.0.2.2:8000';
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      default:
        return 'http://localhost:8000';
    }
  }

  static String baseUrl = defaultBaseUrl;

  static Uri get healthUri => Uri.parse('$baseUrl/');
  static Uri get predictStressUri => Uri.parse('$baseUrl/predict-stress');
  static Uri get tasksUri => Uri.parse('$baseUrl/tasks');
  static Uri taskUri(String taskId) => Uri.parse('$baseUrl/tasks/$taskId');
  static Uri taskCompleteUri(String taskId) => Uri.parse('$baseUrl/tasks/$taskId/complete');
  static Uri get dashboardUri => Uri.parse('$baseUrl/dashboard');
}

