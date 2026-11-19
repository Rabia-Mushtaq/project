import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../core/constants/api_constants.dart';
import '../models/task_model.dart';

class ApiService {
  final http.Client _client;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<bool> isBackendAvailable() async {
    try {
      final response = await _client.get(ApiConstants.healthUri).timeout(const Duration(seconds: 2));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // --- Task Operations ---

  Future<List<TaskModel>> getTasks({String? status, String? priority}) async {
    final queryParams = <String, String>{};
    if (status != null && status.isNotEmpty) queryParams['status'] = status;
    if (priority != null && priority.isNotEmpty) queryParams['priority'] = priority;

    final uri = ApiConstants.tasksUri.replace(queryParameters: queryParams.isEmpty ? null : queryParams);
    final response = await _client.get(uri).timeout(const Duration(seconds: 5));

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => TaskModel.fromJson(json as Map<String, dynamic>)).toList();
    } else {
      throw Exception('Failed to load tasks from backend (${response.statusCode}): ${response.body}');
    }
  }

  Future<TaskModel> getTask(String taskId) async {
    final response = await _client.get(ApiConstants.taskUri(taskId)).timeout(const Duration(seconds: 5));
    if (response.statusCode == 200) {
      return TaskModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    } else {
      throw Exception('Failed to get task $taskId (${response.statusCode})');
    }
  }

  Future<TaskModel> createTask({
    required String title,
    required String description,
    required String priority,
    DateTime? dueDate,
    int difficultyWeight = 2,
    int estimatedMinutes = 60,
  }) async {
    final body = jsonEncode({
      'title': title,
      'description': description,
      'priority': priority,
      'due_date': dueDate?.toIso8601String(),
      'difficulty_weight': difficultyWeight,
      'estimated_minutes': estimatedMinutes,
    });

    final response = await _client.post(
      ApiConstants.tasksUri,
      headers: {'Content-Type': 'application/json'},
      body: body,
    ).timeout(const Duration(seconds: 5));

    if (response.statusCode == 201) {
      return TaskModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    } else {
      throw Exception('Failed to create task on backend (${response.statusCode}): ${response.body}');
    }
  }

  Future<TaskModel> updateTask(TaskModel task) async {
    final body = jsonEncode({
      'title': task.title,
      'description': task.description,
      'priority': task.priority,
      'status': task.isCompleted ? 'completed' : 'pending',
      'due_date': task.dueDate?.toIso8601String(),
      'elapsed_seconds': task.elapsedSeconds,
      'difficulty_weight': task.difficultyWeight,
      'timer_started_at': task.timerStartedAt?.toUtc().toIso8601String(),
      'velocity_score': task.velocityScore,
      'estimated_minutes': task.estimatedMinutes,
    });

    final response = await _client.put(
      ApiConstants.taskUri(task.taskId),
      headers: {'Content-Type': 'application/json'},
      body: body,
    ).timeout(const Duration(seconds: 5));

    if (response.statusCode == 200) {
      return TaskModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    } else {
      throw Exception('Failed to update task ${task.taskId} (${response.statusCode}): ${response.body}');
    }
  }

  Future<void> deleteTask(String taskId) async {
    final response = await _client.delete(ApiConstants.taskUri(taskId)).timeout(const Duration(seconds: 5));
    if (response.statusCode != 200) {
      throw Exception('Failed to delete task $taskId (${response.statusCode})');
    }
  }

  Future<TaskModel> toggleComplete(String taskId) async {
    final response = await _client.patch(
      ApiConstants.taskCompleteUri(taskId),
    ).timeout(const Duration(seconds: 5));

    if (response.statusCode == 200) {
      return TaskModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    } else {
      throw Exception('Failed to toggle task completion (${response.statusCode})');
    }
  }

  Future<TaskModel> saveTimerState({
    required String taskId,
    required int elapsedSeconds,
    DateTime? timerStartedAt,
    double? velocityScore,
    bool complete = false,
  }) async {
    final body = jsonEncode({
      'elapsed_seconds': elapsedSeconds,
      'timer_started_at': timerStartedAt?.toUtc().toIso8601String(),
      'velocity_score': velocityScore,
      'complete': complete,
    });

    final response = await _client.post(
      ApiConstants.taskTimerUri(taskId),
      headers: {'Content-Type': 'application/json'},
      body: body,
    ).timeout(const Duration(seconds: 5));

    if (response.statusCode == 200) {
      return TaskModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    } else {
      throw Exception('Failed to save timer state (${response.statusCode}): ${response.body}');
    }
  }

  // --- Dashboard Operations ---

  Future<Map<String, dynamic>> getDashboard() async {
    final response = await _client.get(ApiConstants.dashboardUri).timeout(const Duration(seconds: 5));
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Failed to fetch dashboard stats (${response.statusCode}): ${response.body}');
    }
  }

  // --- Stress Prediction (Audio Upload) ---

  Future<Map<String, dynamic>> predictStress({
    String? audioFilePath,
    Uint8List? audioBytes,
    String filename = 'audio_sample.wav',
  }) async {
    final request = http.MultipartRequest('POST', ApiConstants.predictStressUri);

    if (audioFilePath != null && audioFilePath.isNotEmpty) {
      final file = File(audioFilePath);
      if (!await file.exists()) {
        throw Exception('Audio file not found at $audioFilePath');
      }
      final bytes = await file.readAsBytes();
      request.files.add(http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: filename,
      ));
    } else if (audioBytes != null && audioBytes.isNotEmpty) {
      request.files.add(http.MultipartFile.fromBytes(
        'file',
        audioBytes,
        filename: filename,
      ));
    } else {
      throw Exception('No audio source provided for stress prediction');
    }

    final streamedResponse = await request.send().timeout(const Duration(seconds: 30));
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Stress prediction failed (${response.statusCode}): ${response.body}');
    }
  }
}

