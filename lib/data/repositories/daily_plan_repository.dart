import 'dart:async';
import 'dart:convert';

import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart';

import '../models/daily_plan_model.dart';
import '../services/api_service.dart';
import '../services/local_db_service.dart';

class DailyPlanRepository {
  final ApiService _apiService;
  final LocalDbService _db;
  String _userId = '';

  DailyPlanRepository({ApiService? apiService, LocalDbService? localDb})
      : _apiService = apiService ?? ApiService(),
        _db = localDb ?? LocalDbService.instance;

  void setUserId(String? userId) {
    _userId = userId ?? '';
  }

  String _todayKey() => DateFormat('yyyy-MM-dd').format(DateTime.now());

  Future<DailyPlanState> load() async {
    final todayKey = _todayKey();
    if (_userId.isEmpty) return DailyPlanState.today();
    if (_userId.isNotEmpty) unawaited(sync(_userId));
    final db = await _db.db;
    final rows = await db.query('daily_plans', where: 'user_id = ? AND date = ? AND deleted_at IS NULL', whereArgs: [_userId, todayKey], limit: 1);
    if (rows.isNotEmpty) return _fromRow(rows.first);
    final prev = await db.query('daily_plans', where: 'user_id = ? AND deleted_at IS NULL', whereArgs: [_userId], orderBy: 'date DESC', limit: 1);
    final state = prev.isNotEmpty ? _fromRow(prev.first).forDate(todayKey) : DailyPlanState.today();
    await _upsertLocal(state, pending: true);
    return state;
  }

  Future<DailyPlanState> save(DailyPlanState state) async {
    if (_userId.isEmpty) return state;
    await _upsertLocal(state, pending: true);
    if (_userId.isNotEmpty) unawaited(sync(_userId));
    return state;
  }

  Future<void> sync(String userId) async {
    if (userId.isEmpty) return;
    _userId = userId;
    await _pushPending(userId);
    await _pullRemote(userId);
  }

  Future<void> _upsertLocal(DailyPlanState state, {required bool pending}) async {
    final db = await _db.db;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.transaction((txn) async {
      await txn.insert('daily_plans', _toRow(state, now: now, pending: pending), conflictAlgorithm: ConflictAlgorithm.replace);
      await _db.enqueueOutbox(txn, userId: _userId, entityType: 'daily_plan', entityId: state.date, operation: 'upsert', payload: _toApi(state, now));
    });
  }

  Future<void> _pushPending(String userId) async {
    final pending = await _db.pendingOutbox(userId);
    for (final row in pending.where((r) => r['entity_type'] == 'daily_plan')) {
      try {
        final payload = jsonDecode(row['payload_json'] as String) as Map<String, dynamic>;
        await _apiService.upsertDailyPlan(payload);
        await _db.markOutboxSynced(row['id'] as int);
      } catch (e) {
        await _db.markOutboxFailed(row['id'] as int, e.toString());
      }
    }
  }

  Future<void> _pullRemote(String userId) async {
    try {
      final since = await _db.getLastPulledAt('daily_plan', userId);
      final remote = await _apiService.getDailyPlans(since: since);
      final db = await _db.db;
      await db.transaction((txn) async {
        for (final item in remote) {
          final state = DailyPlanState.fromJson({
            'date': item['date'],
            'stress_checked': item['stress_checked'],
            'questionnaire_done': item['questionnaire_done'],
            'plan_created': item['plan_created'],
            'questionnaire_score': item['questionnaire_score'],
            'stress_label': item['stress_label'],
            'stress_confidence': item['stress_confidence'],
            'task_ids': item['task_ids'] ?? [],
            'metrics': item['metrics'] ?? [],
          });
          await txn.insert('daily_plans', _toRow(state, now: item['updated_at'] as String? ?? DateTime.now().toUtc().toIso8601String(), pending: false, deletedAt: item['deleted_at'] as String?), conflictAlgorithm: ConflictAlgorithm.replace);
        }
      });
      await _db.setLastPulledAt('daily_plan', userId, DateTime.now().toUtc().toIso8601String());
    } catch (_) {}
  }

  Map<String, dynamic> _toRow(DailyPlanState s, {required String now, required bool pending, String? deletedAt}) => {
    'user_id': _userId,
    'date': s.date,
    'stress_checked': s.stressChecked ? 1 : 0,
    'questionnaire_done': s.questionnaireDone ? 1 : 0,
    'plan_created': s.planCreated ? 1 : 0,
    'questionnaire_score': s.questionnaireScore,
    'stress_label': s.stressLabel,
    'stress_confidence': s.stressConfidence,
    'task_ids_json': jsonEncode(s.taskIds),
    'metrics_json': jsonEncode(s.metrics.map((m) => m.toJson()).toList()),
    'updated_at': now,
    'deleted_at': deletedAt,
    'sync_status': pending ? 'pending' : 'synced',
  };

  Map<String, dynamic> _toApi(DailyPlanState s, String now) => {
    'date': s.date,
    'stress_checked': s.stressChecked,
    'questionnaire_done': s.questionnaireDone,
    'plan_created': s.planCreated,
    'questionnaire_score': s.questionnaireScore,
    'stress_label': s.stressLabel,
    'stress_confidence': s.stressConfidence,
    'task_ids': s.taskIds,
    'metrics': s.metrics.map((m) => m.toJson()).toList(),
    'updated_at': now,
  };

  DailyPlanState _fromRow(Map<String, dynamic> r) => DailyPlanState.fromJson({
    'date': r['date'],
    'stress_checked': (r['stress_checked'] as int? ?? 0) == 1,
    'questionnaire_done': (r['questionnaire_done'] as int? ?? 0) == 1,
    'plan_created': (r['plan_created'] as int? ?? 0) == 1,
    'questionnaire_score': r['questionnaire_score'],
    'stress_label': r['stress_label'],
    'stress_confidence': r['stress_confidence'],
    'task_ids': jsonDecode(r['task_ids_json'] as String? ?? '[]'),
    'metrics': jsonDecode(r['metrics_json'] as String? ?? '[]'),
  });
}
