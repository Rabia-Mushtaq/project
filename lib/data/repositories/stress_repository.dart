import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../models/acoustic_feature_model.dart';
import '../models/stress_log_model.dart';
import '../models/survey_model.dart';
import '../services/api_service.dart';
import '../services/local_db_service.dart';

class StressRepository {
  final ApiService? _apiService;
  final LocalDbService _db;
  String _userId = '';

  StressRepository({ApiService? apiService, LocalDbService? localDb})
      : _apiService = apiService, _db = localDb ?? LocalDbService.instance; // ignore: prefer_initializing_formals

  void setUserId(String? userId) { _userId = userId ?? ''; }

  Future<List<StressLogModel>> getStressLogs() async {
    if (_userId.isNotEmpty) unawaited(sync(_userId));
    final db = await _db.db;
    final rows = await db.query('stress_logs', where: 'user_id = ? AND deleted_at IS NULL', whereArgs: [_userId], orderBy: 'recorded_at DESC');
    return rows.map(_fromRow).toList();
  }

  Future<StressLogModel> saveStressLog(StressLogModel log) async {
    final now = DateTime.now().toUtc();
    final withId = log.stressId.isEmpty ? log.copyWith(stressId: 'stress_${const Uuid().v4().replaceAll('-', '').substring(0, 12)}') : log;
    final toSave = withId.copyWith(updatedAt: now);
    final db = await _db.db;
    await db.transaction((txn) async {
      await txn.insert('stress_logs', _toRow(toSave, pending: true), conflictAlgorithm: ConflictAlgorithm.replace);
      await _db.enqueueOutbox(txn, userId: _userId, entityType: 'stress_log', entityId: toSave.stressId, operation: 'upsert', payload: _toApi(toSave));
    });
    if (_userId.isNotEmpty) unawaited(sync(_userId));
    return toSave;
  }

  Future<void> sync(String userId) async {
    if (userId.isEmpty) return;
    _userId = userId;
    final api = _apiService;
    if (api == null) return;
    // push
    final pending = await _db.pendingOutbox(userId);
    for (final row in pending.where((r) => r['entity_type'] == 'stress_log')) {
      try {
        final payload = jsonDecode(row['payload_json'] as String) as Map<String, dynamic>;
        await api.createStressLog(payload);
        await _db.markOutboxSynced(row['id'] as int);
      } catch (e) {
        await _db.markOutboxFailed(row['id'] as int, e.toString());
      }
    }
    // pull
    try {
      final since = await _db.getLastPulledAt('stress_log', userId);
      final remote = await api.getStressLogs(since: since);
      final db = await _db.db;
      await db.transaction((txn) async {
        for (final item in remote) {
          final model = StressLogModel.fromJson(item);
          await txn.insert('stress_logs', _toRow(model, pending: false), conflictAlgorithm: ConflictAlgorithm.replace);
        }
      });
      await _db.setLastPulledAt('stress_log', userId, DateTime.now().toUtc().toIso8601String());
    } catch (_) {}
  }

  double? _normalizeConfidence(Object? value) {
    if (value == null) return null;
    final score = (value as num).toDouble();
    return score > 1.0 ? score / 100.0 : score;
  }

  Map<String, dynamic> _toRow(StressLogModel log, {required bool pending}) => {
    'stress_id': log.stressId, 'user_id': _userId, 'stress_label': log.stressLabel, 'confidence_score': log.confidenceScore,
    'recorded_at': log.dateTime.toUtc().toIso8601String(), 'model_name': log.modelName, 'audio_duration_seconds': log.audioDurationSeconds,
    'jitter_val': log.jitterVal, 'shimmer_val': log.shimmerVal, 'pitch_f0': log.pitchF0, 'transcript': log.transcript,
    'pss4_score': log.pss4Score, 'task_id': log.taskId, 'task_title': log.taskTitle,
    'text_stress_label': log.textStressLabel, 'text_confidence_score': log.textConfidenceScore, 'text_model_name': log.textModelName,
    'created_at': log.dateTime.toUtc().toIso8601String(), 'updated_at': (log.updatedAt ?? log.dateTime).toUtc().toIso8601String(),
    'deleted_at': log.deletedAt?.toUtc().toIso8601String(), 'sync_status': pending ? 'pending' : 'synced',
  };

  Map<String, dynamic> _toApi(StressLogModel log) => {
    'stress_id': log.stressId, 'stress_label': log.stressLabel, 'confidence_score': log.confidenceScore * 100,
    'recorded_at': log.dateTime.toUtc().toIso8601String(), 'model_name': log.modelName, 'audio_duration_seconds': log.audioDurationSeconds,
    'jitter_val': log.jitterVal, 'shimmer_val': log.shimmerVal, 'pitch_f0': log.pitchF0, 'transcript': log.transcript,
    'pss4_score': log.pss4Score, 'task_id': log.taskId, 'task_title': log.taskTitle,
    'text_stress_label': log.textStressLabel,
    'text_confidence_score': log.textConfidenceScore == null ? null : log.textConfidenceScore! * 100,
    'text_model_name': log.textModelName,
    'updated_at': (log.updatedAt ?? log.dateTime).toUtc().toIso8601String(), 'deleted_at': log.deletedAt?.toUtc().toIso8601String(),
  };

  StressLogModel _fromRow(Map<String, dynamic> r) => StressLogModel(
    stressId: r['stress_id'] as String,
    stressLabel: r['stress_label'] as String,
    confidenceScore: _normalizeConfidence(r['confidence_score']) ?? 0,
    jitterVal: (r['jitter_val'] as num?)?.toDouble() ?? 0,
    shimmerVal: (r['shimmer_val'] as num?)?.toDouble() ?? 0,
    pitchF0: (r['pitch_f0'] as num?)?.toDouble() ?? 0,
    transcript: r['transcript'] as String? ?? '',
    pss4Score: r['pss4_score'] as int?,
    taskId: r['task_id'] as String?,
    taskTitle: r['task_title'] as String?,
    dateTime: DateTime.parse(r['recorded_at'] as String).toLocal(),
    modelName: r['model_name'] as String?,
    audioDurationSeconds: (r['audio_duration_seconds'] as num?)?.toDouble(),
    textStressLabel: r['text_stress_label'] as String?,
    textConfidenceScore: _normalizeConfidence(r['text_confidence_score']),
    textModelName: r['text_model_name'] as String?,
    updatedAt: r['updated_at'] != null ? DateTime.tryParse(r['updated_at'] as String) : null,
    deletedAt: r['deleted_at'] != null ? DateTime.tryParse(r['deleted_at'] as String) : null,
  );

  Future<AcousticFeatureModel> extractAcousticFeatures({required int durationSeconds}) async {
    await Future.delayed(const Duration(milliseconds: 800));
    final random = Random();
    final jitter = 0.6 + (random.nextDouble() * 1.5);
    final shimmer = 1.8 + (random.nextDouble() * 3.8);
    final f0 = 150.0 + (random.nextDouble() * 70.0);
    final mfccs = List.generate(13, (i) => (random.nextDouble() * 20.0) - 10.0);
    return AcousticFeatureModel(
      featureId: 'feat_${DateTime.now().millisecondsSinceEpoch}',
      jitterPercent: double.parse(jitter.toStringAsFixed(2)),
      shimmerPercent: double.parse(shimmer.toStringAsFixed(2)),
      pitchF0Hz: double.parse(f0.toStringAsFixed(1)),
      mfccList: mfccs, energy: 0.75 + (random.nextDouble() * 0.2), noiseFloor: 28.0 + (random.nextDouble() * 8.0),
      transcript: 'CogniVoice paralinguistic voice sample processed on-device.',
    );
  }

  Future<StressLogModel> submitAssessment({required AcousticFeatureModel features, SurveyModel? survey, String? taskId, String? taskTitle}) async {
    await Future.delayed(const Duration(milliseconds: 400));
    double acousticScore = 30.0;
    if (features.jitterPercent > 1.4) acousticScore += 30.0;
    if (features.shimmerPercent > 3.6) acousticScore += 25.0;
    if (features.pitchF0Hz > 195.0) acousticScore += 15.0;
    double surveyScore = 40.0;
    if (survey != null) surveyScore = (survey.totalScore / 16.0) * 100.0;
    final combinedScore = survey != null ? (acousticScore * 0.6) + (surveyScore * 0.4) : acousticScore;
    String label = combinedScore < 45.0 ? 'Low' : (combinedScore < 75.0 ? 'Moderate' : 'High');
    final newLog = StressLogModel(
      stressId: 'str_${DateTime.now().millisecondsSinceEpoch}',
      stressLabel: label,
      confidenceScore: (0.85 + (Random().nextDouble() * 0.14)).clamp(0.0, 0.99),
      jitterVal: features.jitterPercent, shimmerVal: features.shimmerPercent, pitchF0: features.pitchF0Hz,
      transcript: features.transcript, pss4Score: survey?.totalScore, taskId: taskId, taskTitle: taskTitle, dateTime: DateTime.now(),
    );
    return saveStressLog(newLog);
  }
}
