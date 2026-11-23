import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import '../repositories/daily_plan_repository.dart';
import '../repositories/feedback_repository.dart';
import '../repositories/stress_repository.dart';
import '../repositories/task_repository.dart';

class SyncService {
  final TaskRepository taskRepository;
  final StressRepository stressRepository;
  final FeedbackRepository feedbackRepository;
  final DailyPlanRepository dailyPlanRepository;
  final Connectivity _connectivity;
  StreamSubscription<List<ConnectivityResult>>? _sub;
  bool _syncing = false;

  SyncService({
    required this.taskRepository,
    required this.stressRepository,
    required this.feedbackRepository,
    required this.dailyPlanRepository,
    Connectivity? connectivity,
  }) : _connectivity = connectivity ?? Connectivity();

  void start(String userId) {
    _sub?.cancel();
    _sub = _connectivity.onConnectivityChanged.listen((results) {
      final online = results.any((r) => r != ConnectivityResult.none);
      if (online) unawaited(syncAll(userId));
    });
    unawaited(syncAll(userId));
  }

  Future<void> syncAll(String userId) async {
    if (_syncing || userId.isEmpty) return;
    _syncing = true;
    try {
      await taskRepository.sync(userId);
      await stressRepository.sync(userId);
      await feedbackRepository.sync(userId);
      await dailyPlanRepository.sync(userId);
    } catch (e) {
      debugPrint('SyncService error: $e');
    } finally {
      _syncing = false;
    }
  }

  void dispose() {
    _sub?.cancel();
  }
}
