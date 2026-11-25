import 'dart:async';
import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../models/feedback_model.dart';
import '../services/api_service.dart';
import '../services/local_db_service.dart';

class FeedbackRepository {
  final ApiService? _apiService;
  final LocalDbService _db;
  String _userId = '';

  FeedbackRepository({ApiService? apiService, LocalDbService? localDb})
      : _apiService = apiService, _db = localDb ?? LocalDbService.instance; // ignore: prefer_initializing_formals

  void setUserId(String? userId) { _userId = userId ?? ''; }

  Future<List<FeedbackModel>> getFeedbacks() async {
    if (_userId.isNotEmpty) unawaited(sync(_userId));
    final db = await _db.db;
    final rows = await db.query('feedbacks', where: 'user_id = ? AND deleted_at IS NULL', whereArgs: [_userId], orderBy: 'created_at DESC');
    return rows.map(_fromRow).toList();
  }

  Future<FeedbackModel> submitFeedback({required int rating, required String description, required bool accuracyMatch, required String category}) async {
    final now = DateTime.now().toUtc();
    final feedback = FeedbackModel(
      feedId: 'feed_${const Uuid().v4().replaceAll('-', '').substring(0, 12)}',
      rating: rating, description: description, accuracyMatch: accuracyMatch, category: category, createdAt: now, updatedAt: now,
    );
    final db = await _db.db;
    await db.transaction((txn) async {
      await txn.insert('feedbacks', _toRow(feedback, pending: true), conflictAlgorithm: ConflictAlgorithm.replace);
      await _db.enqueueOutbox(txn, userId: _userId, entityType: 'feedback', entityId: feedback.feedId, operation: 'upsert', payload: _toApi(feedback));
    });
    if (_userId.isNotEmpty) unawaited(sync(_userId));
    return feedback;
  }

  Future<void> sync(String userId) async {
    if (userId.isEmpty) return;
    _userId = userId;
    final api = _apiService;
    if (api == null) return;
    final pending = await _db.pendingOutbox(userId);
    for (final row in pending.where((r) => r['entity_type'] == 'feedback')) {
      try {
        final payload = jsonDecode(row['payload_json'] as String) as Map<String, dynamic>;
        await api.createFeedback(payload);
        await _db.markOutboxSynced(row['id'] as int);
      } catch (e) {
        await _db.markOutboxFailed(row['id'] as int, e.toString());
      }
    }
    try {
      final since = await _db.getLastPulledAt('feedback', userId);
      final remote = await api.getFeedback(since: since);
      final db = await _db.db;
      await db.transaction((txn) async {
        for (final item in remote) {
          final model = FeedbackModel.fromJson(item);
          await txn.insert('feedbacks', _toRow(model, pending: false), conflictAlgorithm: ConflictAlgorithm.replace);
        }
      });
      await _db.setLastPulledAt('feedback', userId, DateTime.now().toUtc().toIso8601String());
    } catch (_) {}
  }

  Map<String, dynamic> _toRow(FeedbackModel f, {required bool pending}) => {
    'feed_id': f.feedId, 'user_id': _userId, 'rating': f.rating, 'description': f.description,
    'accuracy_match': f.accuracyMatch ? 1 : 0, 'category': f.category,
    'created_at': f.createdAt.toUtc().toIso8601String(), 'updated_at': (f.updatedAt ?? f.createdAt).toUtc().toIso8601String(),
    'deleted_at': f.deletedAt?.toUtc().toIso8601String(), 'sync_status': pending ? 'pending' : 'synced',
  };

  Map<String, dynamic> _toApi(FeedbackModel f) => {
    'feed_id': f.feedId, 'rating': f.rating, 'description': f.description, 'accuracy_match': f.accuracyMatch,
    'category': f.category, 'created_at': f.createdAt.toUtc().toIso8601String(),
    'updated_at': (f.updatedAt ?? f.createdAt).toUtc().toIso8601String(), 'deleted_at': f.deletedAt?.toUtc().toIso8601String(),
  };

  FeedbackModel _fromRow(Map<String, dynamic> r) => FeedbackModel(
    feedId: r['feed_id'] as String, rating: r['rating'] as int, description: r['description'] as String? ?? '',
    accuracyMatch: (r['accuracy_match'] as int? ?? 0) == 1, category: r['category'] as String? ?? 'General',
    createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
    updatedAt: r['updated_at'] != null ? DateTime.tryParse(r['updated_at'] as String) : null,
    deletedAt: r['deleted_at'] != null ? DateTime.tryParse(r['deleted_at'] as String) : null,
  );
}
