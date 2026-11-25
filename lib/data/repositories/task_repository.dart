import 'dart:async';
import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/task_time_config.dart';
import '../models/task_model.dart';
import '../services/api_service.dart';
import '../services/local_db_service.dart';

class TaskRepository {
  final ApiService _apiService;
  final LocalDbService _db;
  String _userId = '';

  TaskRepository({ApiService? apiService, LocalDbService? localDb}) 
      : _apiService = apiService ?? ApiService(), _db = localDb ?? LocalDbService.instance;

  void setUserId(String? userId) { _userId = userId ?? ''; }

  Future<List<TaskModel>> getTasks({String? query, TaskDifficulty? difficulty, String? priority, TaskStatus? status}) async {
    if (_userId.isNotEmpty) unawaited(sync(_userId));
    final db = await _db.db;
    final rows = await db.query('tasks', where: 'user_id = ? AND deleted_at IS NULL', whereArgs: [_userId], orderBy: 'created_at DESC');
    var result = rows.map(_fromRow).toList();
    if (query != null && query.trim().isNotEmpty) {
      final q = query.toLowerCase().trim();
      result = result.where((t) => t.title.toLowerCase().contains(q) || t.description.toLowerCase().contains(q)).toList();
    }
    if (priority != null && priority.isNotEmpty && priority.toLowerCase() != 'all') {
      result = result.where((t) => t.priority.toLowerCase() == priority.toLowerCase()).toList();
    } else if (difficulty != null) {
      result = result.where((t) => t.difficulty == difficulty).toList();
    }
    if (status != null) result = result.where((t) => t.status == status).toList();
    return result;
  }

  Future<TaskModel> addTask({required String title, required String description, required TaskDifficulty difficulty, String? priority, DateTime? dueDate, int? estimatedMinutes}) async {
    final finalPriority = priority ?? (difficulty == TaskDifficulty.low ? 'Low' : (difficulty == TaskDifficulty.high ? 'High' : 'Medium'));
    final minutes = estimatedMinutes ?? TaskTimeConfig.defaultMinutesFor(finalPriority);
    final now = DateTime.now().toUtc();
    final task = TaskModel(
      taskId: 'task_${const Uuid().v4().replaceAll('-', '').substring(0, 12)}',
      title: title, description: description, difficulty: difficulty, priority: finalPriority,
      status: TaskStatus.todo, dueDate: dueDate, estimatedMinutes: minutes, createdAt: now, updatedAt: now,
    );
    await _upsertLocal(task, pending: true);
    if (_userId.isNotEmpty) unawaited(sync(_userId));
    return task;
  }

  Future<TaskModel> updateTask(TaskModel updated) async {
    final task = updated.copyWith(updatedAt: DateTime.now().toUtc());
    await _upsertLocal(task, pending: true);
    if (_userId.isNotEmpty) unawaited(sync(_userId));
    return task;
  }

  Future<void> deleteTask(String taskId) async {
    final db = await _db.db;
    final now = DateTime.now().toUtc().toIso8601String();
    final rows = await db.query('tasks', where: 'task_id = ? AND user_id = ?', whereArgs: [taskId, _userId], limit: 1);
    if (rows.isEmpty) return;
    final task = _fromRow(rows.first).copyWith(deletedAt: DateTime.now().toUtc(), updatedAt: DateTime.now().toUtc());
    await db.transaction((txn) async {
      await txn.update('tasks', {'deleted_at': now, 'updated_at': now, 'sync_status': 'pending'}, where: 'task_id = ? AND user_id = ?', whereArgs: [taskId, _userId]);
      await _db.enqueueOutbox(txn, userId: _userId, entityType: 'task', entityId: taskId, operation: 'upsert', payload: _toApi(task));
    });
    if (_userId.isNotEmpty) unawaited(sync(_userId));
  }

  Future<TaskModel> toggleComplete(String taskId) async {
    final db = await _db.db;
    final rows = await db.query('tasks', where: 'task_id = ? AND user_id = ?', whereArgs: [taskId, _userId], limit: 1);
    if (rows.isEmpty) throw Exception('Task not found');
    final cur = _fromRow(rows.first);
    final newStatus = cur.status == TaskStatus.completed ? TaskStatus.todo : TaskStatus.completed;
    final updated = cur.copyWith(status: newStatus, completedAt: newStatus == TaskStatus.completed ? DateTime.now().toUtc() : null, endTime: newStatus == TaskStatus.completed ? DateTime.now() : null, updatedAt: DateTime.now().toUtc());
    await _upsertLocal(updated, pending: true);
    if (_userId.isNotEmpty) unawaited(sync(_userId));
    return updated;
  }

  Future<TaskModel> saveTimerState(TaskModel task, {required bool complete}) async {
    final updated = task.copyWith(status: complete ? TaskStatus.completed : task.status, completedAt: complete ? DateTime.now().toUtc() : task.completedAt, updatedAt: DateTime.now().toUtc());
    await _upsertLocal(updated, pending: true);
    if (_userId.isNotEmpty) unawaited(sync(_userId));
    return updated;
  }

  double velocityFor(TaskModel task, int elapsedSeconds) {
    final minutes = elapsedSeconds > 0 ? elapsedSeconds / 60.0 : 1.0;
    return ((task.difficultyWeight * 10.0) / (minutes > 0 ? minutes : 1.0)).clamp(1.0, 10.0);
  }

  Future<void> sync(String userId) async {
    if (userId.isEmpty) return;
    _userId = userId;
    await _pushPending(userId);
    await _pullRemote(userId);
  }

  Future<void> _upsertLocal(TaskModel task, {required bool pending}) async {
    final db = await _db.db;
    await db.transaction((txn) async {
      await txn.insert('tasks', _toRow(task, pending: pending), conflictAlgorithm: ConflictAlgorithm.replace);
      await _db.enqueueOutbox(txn, userId: _userId, entityType: 'task', entityId: task.taskId, operation: 'upsert', payload: _toApi(task));
    });
  }

  Future<void> _pushPending(String userId) async {
    final pending = await _db.pendingOutbox(userId);
    for (final row in pending.where((r) => r['entity_type'] == 'task')) {
      try {
        final payload = jsonDecode(row['payload_json'] as String) as Map<String, dynamic>;
        await _apiService.createTask(
          taskId: payload['task_id'] as String?,
          title: payload['title'] as String? ?? '',
          description: payload['description'] as String? ?? '',
          priority: payload['priority'] as String? ?? 'Medium',
          dueDate: payload['due_date'] != null ? DateTime.tryParse(payload['due_date'] as String) : null,
          difficultyWeight: (payload['difficulty_weight'] as num?)?.toInt() ?? 2,
          estimatedMinutes: (payload['estimated_minutes'] as num?)?.toInt() ?? 60,
          status: payload['status'] as String?,
          createdAt: payload['created_at'] != null ? DateTime.tryParse(payload['created_at'] as String) : null,
          completedAt: payload['completed_at'] != null ? DateTime.tryParse(payload['completed_at'] as String) : null,
          elapsedSeconds: (payload['elapsed_seconds'] as num?)?.toInt(),
          timerStartedAt: payload['timer_started_at'] != null ? DateTime.tryParse(payload['timer_started_at'] as String) : null,
          velocityScore: (payload['velocity_score'] as num?)?.toDouble(),
          updatedAt: payload['updated_at'] != null ? DateTime.tryParse(payload['updated_at'] as String) : null,
          deletedAt: payload['deleted_at'] != null ? DateTime.tryParse(payload['deleted_at'] as String) : null,
        );
        await _db.markOutboxSynced(row['id'] as int);
      } catch (e) {
        await _db.markOutboxFailed(row['id'] as int, e.toString());
      }
    }
  }

  Future<void> _pullRemote(String userId) async {
    try {
      final since = await _db.getLastPulledAt('task', userId);
      final remote = await _apiService.getTasks(since: since);
      final db = await _db.db;
      await db.transaction((txn) async {
        for (final task in remote) {
          await txn.insert('tasks', _toRow(task, pending: false), conflictAlgorithm: ConflictAlgorithm.replace);
        }
      });
      await _db.setLastPulledAt('task', userId, DateTime.now().toUtc().toIso8601String());
      await db.update('tasks', {'sync_status': 'synced'}, where: 'user_id = ? AND sync_status = ?', whereArgs: [userId, 'pending']);
      // Mark only pushed items synced is hard; simple approach: pending rows with synced outbox already handled.
    } catch (_) {}
  }

  Map<String, dynamic> _toRow(TaskModel t, {required bool pending}) => {
    'task_id': t.taskId, 'user_id': _userId, 'title': t.title, 'description': t.description, 'priority': t.priority,
    'status': t.isCompleted ? 'completed' : 'pending', 'due_date': t.dueDate?.toIso8601String(),
    'created_at': t.createdAt.toIso8601String(), 'completed_at': t.completedAt?.toIso8601String(),
    'elapsed_seconds': t.elapsedSeconds, 'difficulty_weight': t.difficultyWeight,
    'timer_started_at': t.timerStartedAt?.toIso8601String(), 'velocity_score': t.velocityScore,
    'estimated_minutes': t.estimatedMinutes, 'updated_at': (t.updatedAt ?? t.createdAt).toIso8601String(),
    'deleted_at': t.deletedAt?.toIso8601String(), 'sync_status': pending ? 'pending' : 'synced',
  };

  Map<String, dynamic> _toApi(TaskModel t) => {
    'task_id': t.taskId, 'title': t.title, 'description': t.description, 'priority': t.priority,
    'status': t.isCompleted ? 'completed' : 'pending', 'due_date': t.dueDate?.toIso8601String(),
    'created_at': t.createdAt.toIso8601String(), 'completed_at': t.completedAt?.toIso8601String(),
    'elapsed_seconds': t.elapsedSeconds, 'difficulty_weight': t.difficultyWeight,
    'timer_started_at': t.timerStartedAt?.toIso8601String(), 'velocity_score': t.velocityScore,
    'estimated_minutes': t.estimatedMinutes, 'updated_at': (t.updatedAt ?? t.createdAt).toIso8601String(),
    'deleted_at': t.deletedAt?.toIso8601String(),
  };

  TaskModel _fromRow(Map<String, dynamic> r) => TaskModel.fromJson({
    'task_id': r['task_id'], 'title': r['title'], 'description': r['description'], 'priority': r['priority'],
    'status': r['status'], 'due_date': r['due_date'], 'created_at': r['created_at'], 'completed_at': r['completed_at'],
    'elapsed_seconds': r['elapsed_seconds'], 'difficulty_weight': r['difficulty_weight'],
    'timer_started_at': r['timer_started_at'], 'velocity_score': r['velocity_score'],
    'estimated_minutes': r['estimated_minutes'], 'updated_at': r['updated_at'], 'deleted_at': r['deleted_at'],
  });
}
