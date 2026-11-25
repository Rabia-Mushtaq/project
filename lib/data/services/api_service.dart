import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../core/constants/api_constants.dart';
import '../models/task_model.dart';
import 'token_storage.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  const ApiException(this.message, {this.statusCode});
  bool get isAuthError => statusCode == 401 || statusCode == 403;
  @override
  String toString() => message;
}

class NetworkException implements Exception {
  final String message;
  const NetworkException([this.message = 'Network unavailable']);
  @override
  String toString() => message;
}

class ApiService {
  final http.Client _client;
  final TokenStorage _tokenStorage;

  ApiService({http.Client? client, TokenStorage? tokenStorage})
      : _client = client ?? http.Client(),
        _tokenStorage = tokenStorage ?? TokenStorage();

  Future<Map<String, String>> _headers({bool json = false, bool auth = true}) async {
    final headers = <String, String>{};
    if (json) headers['Content-Type'] = 'application/json';
    if (auth) {
      final token = await _tokenStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<http.Response> _authedGet(Uri uri) async {
    try {
      var res = await _client.get(uri, headers: await _headers()).timeout(const Duration(seconds: 8));
      if (res.statusCode == 401 && await _refreshToken()) {
        res = await _client.get(uri, headers: await _headers()).timeout(const Duration(seconds: 8));
      }
      return res;
    } catch (e) {
      _throwMapped(e, 'Request failed');
    }
  }

  Future<http.Response> _authedSend(Future<http.Response> Function(Map<String, String> headers) send) async {
    try {
      var res = await send(await _headers(json: true)).timeout(const Duration(seconds: 8));
      if (res.statusCode == 401 && await _refreshToken()) {
        res = await send(await _headers(json: true)).timeout(const Duration(seconds: 8));
      }
      return res;
    } catch (e) {
      _throwMapped(e, 'Request failed');
    }
  }

  bool _isNetworkError(Object e) {
    return e is SocketException ||
        e is TimeoutException ||
        e is http.ClientException ||
        e is HandshakeException;
  }

  Never _throwMapped(Object e, String fallback) {
    if (e is ApiException || e is NetworkException) throw e;
    if (_isNetworkError(e)) throw const NetworkException();
    throw ApiException(fallback);
  }

  Future<bool> _refreshToken() async {
    final refresh = await _tokenStorage.getRefreshToken();
    if (refresh == null || refresh.isEmpty) return false;
    try {
      final res = await _client
          .post(ApiConstants.authRefreshUri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({'refresh_token': refresh}))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        await _tokenStorage.saveTokens(
          accessToken: data['access_token'] as String,
          refreshToken: refresh,
        );
        return true;
      }
      if (res.statusCode == 401 || res.statusCode == 403) {
        await _tokenStorage.clear();
      }
      return false;
    } catch (e) {
      if (_isNetworkError(e)) return false;
      await _tokenStorage.clear();
      return false;
    }
  }

  Future<bool> isBackendAvailable() async {
    try {
      final response = await _client.get(ApiConstants.healthUri).timeout(const Duration(seconds: 2));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // --- Auth ---
  Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    required String fullName,
    String role = 'user',
  }) async {
    try {
      final res = await _client
          .post(ApiConstants.authRegisterUri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'email': email,
                'password': password,
                'full_name': fullName,
                'role': role,
              }))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 201) return jsonDecode(res.body) as Map<String, dynamic>;
      throw ApiException(_err(res, 'Registration failed'), statusCode: res.statusCode);
    } catch (e) {
      _throwMapped(e, 'Registration failed');
    }
  }

  Future<Map<String, dynamic>> login({required String email, required String password}) async {
    try {
      final res = await _client
          .post(ApiConstants.authLoginUri,
              headers: {'Content-Type': 'application/x-www-form-urlencoded'},
              body: {'username': email, 'password': password})
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        await _tokenStorage.saveTokens(
          accessToken: data['access_token'] as String,
          refreshToken: data['refresh_token'] as String,
        );
        return data;
      }
      throw ApiException(_err(res, 'Login failed'), statusCode: res.statusCode);
    } catch (e) {
      _throwMapped(e, 'Login failed');
    }
  }

  Future<Map<String, dynamic>> me() async {
    final res = await _authedGet(ApiConstants.authMeUri);
    if (res.statusCode == 200) return jsonDecode(res.body) as Map<String, dynamic>;
    throw ApiException(_err(res, 'Failed to load user'), statusCode: res.statusCode);
  }

  Future<void> logout() async {
    final refresh = await _tokenStorage.getRefreshToken();
    try {
      if (refresh != null) {
        await _client.post(ApiConstants.authLogoutUri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'refresh_token': refresh}));
      }
    } catch (_) {}
    await _tokenStorage.clear();
  }

  // --- Task Operations ---
  Future<List<TaskModel>> getTasks({String? status, String? priority, String? since}) async {
    final queryParams = <String, String>{};
    if (status != null && status.isNotEmpty) queryParams['status'] = status;
    if (priority != null && priority.isNotEmpty) queryParams['priority'] = priority;
    if (since != null && since.isNotEmpty) queryParams['since'] = since;
    final uri = ApiConstants.tasksUri.replace(queryParameters: queryParams.isEmpty ? null : queryParams);
    final response = await _authedGet(uri);
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => TaskModel.fromJson(json as Map<String, dynamic>)).toList();
    }
    throw Exception(_err(response, 'Failed to load tasks'));
  }

  Future<TaskModel> getTask(String taskId) async {
    final response = await _authedGet(ApiConstants.taskUri(taskId));
    if (response.statusCode == 200) return TaskModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    throw Exception(_err(response, 'Failed to get task'));
  }

  Future<TaskModel> createTask({
    required String title,
    required String description,
    required String priority,
    DateTime? dueDate,
    int difficultyWeight = 2,
    int estimatedMinutes = 60,
    String? taskId,
    String? status,
    DateTime? createdAt,
    DateTime? completedAt,
    int? elapsedSeconds,
    DateTime? timerStartedAt,
    double? velocityScore,
    DateTime? updatedAt,
    DateTime? deletedAt,
  }) async {
    final body = jsonEncode({
      'task_id': taskId, 'title': title, 'description': description, 'priority': priority,
      'status': status, 'due_date': dueDate?.toIso8601String(), 'difficulty_weight': difficultyWeight,
      'estimated_minutes': estimatedMinutes, 'created_at': createdAt?.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(), 'elapsed_seconds': elapsedSeconds,
      'timer_started_at': timerStartedAt?.toIso8601String(), 'velocity_score': velocityScore,
      'updated_at': updatedAt?.toIso8601String(), 'deleted_at': deletedAt?.toIso8601String(),
    });
    final response = await _authedSend((h) => _client.post(ApiConstants.tasksUri, headers: h, body: body));
    if (response.statusCode == 201) return TaskModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    throw Exception(_err(response, 'Failed to create task'));
  }

  Future<TaskModel> updateTask(TaskModel task) async {
    final body = jsonEncode({
      'title': task.title, 'description': task.description, 'priority': task.priority,
      'status': task.isCompleted ? 'completed' : 'pending', 'due_date': task.dueDate?.toIso8601String(),
      'elapsed_seconds': task.elapsedSeconds, 'difficulty_weight': task.difficultyWeight,
      'timer_started_at': task.timerStartedAt?.toUtc().toIso8601String(),
      'velocity_score': task.velocityScore, 'estimated_minutes': task.estimatedMinutes,
      'completed_at': task.completedAt?.toUtc().toIso8601String(),
      'updated_at': task.updatedAt?.toUtc().toIso8601String(),
      'deleted_at': task.deletedAt?.toUtc().toIso8601String(),
    });
    final response = await _authedSend((h) => _client.put(ApiConstants.taskUri(task.taskId), headers: h, body: body));
    if (response.statusCode == 200) return TaskModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    throw Exception(_err(response, 'Failed to update task'));
  }

  Future<void> deleteTask(String taskId) async {
    var response = await _client.delete(ApiConstants.taskUri(taskId), headers: await _headers()).timeout(const Duration(seconds: 8));
    if (response.statusCode == 401 && await _refreshToken()) {
      response = await _client.delete(ApiConstants.taskUri(taskId), headers: await _headers()).timeout(const Duration(seconds: 8));
    }
    if (response.statusCode != 200) throw Exception(_err(response, 'Failed to delete task'));
  }

  Future<TaskModel> toggleComplete(String taskId) async {
    final response = await _authedSend((h) => _client.patch(ApiConstants.taskCompleteUri(taskId), headers: h));
    if (response.statusCode == 200) return TaskModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    throw Exception(_err(response, 'Failed to toggle task'));
  }

  Future<TaskModel> saveTimerState({
    required String taskId, required int elapsedSeconds, DateTime? timerStartedAt, double? velocityScore, bool complete = false,
  }) async {
    final body = jsonEncode({
      'elapsed_seconds': elapsedSeconds, 'timer_started_at': timerStartedAt?.toUtc().toIso8601String(),
      'velocity_score': velocityScore, 'complete': complete,
    });
    final response = await _authedSend((h) => _client.post(ApiConstants.taskTimerUri(taskId), headers: h, body: body));
    if (response.statusCode == 200) return TaskModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    throw Exception(_err(response, 'Failed to save timer'));
  }

  Future<Map<String, dynamic>> getDashboard() async {
    final response = await _authedGet(ApiConstants.dashboardUri);
    if (response.statusCode == 200) return jsonDecode(response.body) as Map<String, dynamic>;
    throw Exception(_err(response, 'Failed to fetch dashboard'));
  }

  // --- Daily Plans ---
  Future<List<Map<String, dynamic>>> getDailyPlans({String? since}) async {
    final uri = since == null ? ApiConstants.dailyPlansUri : ApiConstants.dailyPlansUri.replace(queryParameters: {'since': since});
    final res = await _authedGet(uri);
    if (res.statusCode == 200) return (jsonDecode(res.body) as List).cast<Map<String, dynamic>>();
    throw Exception(_err(res, 'Failed to load daily plans'));
  }

  Future<Map<String, dynamic>> upsertDailyPlan(Map<String, dynamic> body) async {
    final res = await _authedSend((h) => _client.put(ApiConstants.dailyPlansUri, headers: h, body: jsonEncode(body)));
    if (res.statusCode == 200) return jsonDecode(res.body) as Map<String, dynamic>;
    throw Exception(_err(res, 'Failed to save daily plan'));
  }

  // --- Stress Logs / Feedback ---
  Future<List<Map<String, dynamic>>> getStressLogs({String? since}) async {
    final uri = since == null ? ApiConstants.stressLogsUri : ApiConstants.stressLogsUri.replace(queryParameters: {'since': since});
    final res = await _authedGet(uri);
    if (res.statusCode == 200) return (jsonDecode(res.body) as List).cast<Map<String, dynamic>>();
    throw Exception(_err(res, 'Failed to load stress logs'));
  }

  Future<Map<String, dynamic>> createStressLog(Map<String, dynamic> body) async {
    final res = await _authedSend((h) => _client.post(ApiConstants.stressLogsUri, headers: h, body: jsonEncode(body)));
    if (res.statusCode == 201) return jsonDecode(res.body) as Map<String, dynamic>;
    throw Exception(_err(res, 'Failed to save stress log'));
  }

  Future<List<Map<String, dynamic>>> getFeedback({String? since}) async {
    final uri = since == null ? ApiConstants.feedbackUri : ApiConstants.feedbackUri.replace(queryParameters: {'since': since});
    final res = await _authedGet(uri);
    if (res.statusCode == 200) return (jsonDecode(res.body) as List).cast<Map<String, dynamic>>();
    throw Exception(_err(res, 'Failed to load feedback'));
  }

  Future<Map<String, dynamic>> createFeedback(Map<String, dynamic> body) async {
    final res = await _authedSend((h) => _client.post(ApiConstants.feedbackUri, headers: h, body: jsonEncode(body)));
    if (res.statusCode == 201) return jsonDecode(res.body) as Map<String, dynamic>;
    throw Exception(_err(res, 'Failed to submit feedback'));
  }

  // --- Stress Prediction (Audio Upload) ---
  Future<Map<String, dynamic>> predictStress({
    String? audioFilePath, Uint8List? audioBytes, String filename = 'audio_sample.wav',
  }) async {
    Future<http.StreamedResponse> send() async {
      final request = http.MultipartRequest('POST', ApiConstants.predictStressUri);
      final token = await _tokenStorage.getAccessToken();
      if (token != null) request.headers['Authorization'] = 'Bearer $token';
      if (audioFilePath != null && audioFilePath.isNotEmpty) {
        final file = File(audioFilePath);
        if (!await file.exists()) throw const ApiException('Audio file not found');
        request.files.add(http.MultipartFile.fromBytes('file', await file.readAsBytes(), filename: filename));
      } else if (audioBytes != null && audioBytes.isNotEmpty) {
        request.files.add(http.MultipartFile.fromBytes('file', audioBytes, filename: filename));
      } else {
        throw const ApiException('No audio source provided for stress prediction');
      }
      return request.send().timeout(const Duration(seconds: 30));
    }

    try {
      var streamed = await send();
      var response = await http.Response.fromStream(streamed);
      if (response.statusCode == 401 && await _refreshToken()) {
        streamed = await send();
        response = await http.Response.fromStream(streamed);
      }
      if (response.statusCode == 200) return jsonDecode(response.body) as Map<String, dynamic>;
      throw ApiException(_err(response, 'Stress prediction failed'), statusCode: response.statusCode);
    } catch (e) {
      _throwMapped(e, 'Stress prediction failed');
    }
  }

  String _err(http.Response res, String fallback) {
    try {
      final data = jsonDecode(res.body);
      if (data is Map && data['detail'] != null) return data['detail'].toString();
    } catch (_) {}
    return '$fallback (${res.statusCode})';
  }

  bool isNetworkError(Object e) => e is NetworkException || _isNetworkError(e);
  bool isAuthError(Object e) => e is ApiException && e.isAuthError;
}
