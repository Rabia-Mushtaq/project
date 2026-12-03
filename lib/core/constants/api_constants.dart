import 'package:flutter/foundation.dart';

class ApiConstants {
  // Android emulator reaches the host machine through 10.0.2.2.
  // iOS simulator and desktop-class localhost resolve to the host directly.
  // Physical Android/iOS devices must override baseUrl with the PC LAN IP.
  static String get defaultBaseUrl {
    if (defaultTargetPlatform == TargetPlatform.android) {
      // change on the basis of your local machine IP address
      // return 'http://10.0.2.2:8000';
      // return 'http://10.20.87.165:8000';
      return 'http://10.47.0.164:8000';
      // return 'http://192.168.100.11:8000';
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
  static Uri get authRegisterUri => Uri.parse('$baseUrl/auth/register');
  static Uri get authLoginUri => Uri.parse('$baseUrl/auth/login');
  static Uri get authRefreshUri => Uri.parse('$baseUrl/auth/refresh');
  static Uri get authMeUri => Uri.parse('$baseUrl/auth/me');
  static Uri get authLogoutUri => Uri.parse('$baseUrl/auth/logout');
  static Uri get stressLogsUri => Uri.parse('$baseUrl/stress-logs');
  static Uri get feedbackUri => Uri.parse('$baseUrl/feedback');
  static Uri get dailyPlansUri => Uri.parse('$baseUrl/daily-plans');
}
