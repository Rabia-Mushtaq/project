import 'package:flutter/foundation.dart';

class ApiConstants {
  // Android emulator reaches the host machine through 10.0.2.2.
  // iOS simulator and desktop-class localhost resolve to the host directly.
  // Physical Android/iOS devices must override baseUrl with the PC LAN IP.
  static String get defaultBaseUrl {
    if (defaultTargetPlatform == TargetPlatform.android) {
      // return 'http://10.0.2.2:8000';
      return 'http://10.47.0.164:8000';
    }
    return 'http://localhost:8000';
  }

  static String baseUrl = defaultBaseUrl;

  static Uri get healthUri => Uri.parse('$baseUrl/');
  static Uri get predictStressUri => Uri.parse('$baseUrl/predict-stress');
  static Uri get tasksUri => Uri.parse('$baseUrl/tasks');
  static Uri taskUri(String taskId) => Uri.parse('$baseUrl/tasks/$taskId');
  static Uri taskCompleteUri(String taskId) =>
      Uri.parse('$baseUrl/tasks/$taskId/complete');
  static Uri taskTimerUri(String taskId) =>
      Uri.parse('$baseUrl/tasks/$taskId/timer');
  static Uri get dashboardUri => Uri.parse('$baseUrl/dashboard');
}
