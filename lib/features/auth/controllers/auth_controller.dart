import 'package:flutter/material.dart';
import '../../../core/utils/safe_notifier.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/daily_plan_repository.dart';
import '../../../data/repositories/feedback_repository.dart';
import '../../../data/repositories/stress_repository.dart';
import '../../../data/repositories/task_repository.dart';
import '../../../data/services/local_db_service.dart';
import '../../../data/services/sync_service.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthController extends ChangeNotifier with SafeNotifier {
  final AuthRepository _repo;
  final TaskRepository? _taskRepo;
  final StressRepository? _stressRepo;
  final FeedbackRepository? _feedbackRepo;
  final DailyPlanRepository? _dailyPlanRepo;
  final SyncService? _syncService;
  AuthStatus _status = AuthStatus.unknown;
  UserModel? _user;
  String? _errorMessage;
  bool _isLoading = false;

  AuthController(this._repo, {TaskRepository? taskRepository, StressRepository? stressRepository, FeedbackRepository? feedbackRepository, DailyPlanRepository? dailyPlanRepository, SyncService? syncService})
      : _taskRepo = taskRepository, _stressRepo = stressRepository, _feedbackRepo = feedbackRepository, _dailyPlanRepo = dailyPlanRepository, _syncService = syncService; // ignore: prefer_initializing_formals

  AuthStatus get status => _status;
  UserModel? get user => _user;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _status == AuthStatus.authenticated;

  Future<void> restoreSession() async {
    _isLoading = true;
    safeNotifyListeners();
    try {
      if (!await _repo.hasToken()) {
        _status = AuthStatus.unauthenticated;
        _user = null;
      } else {
        _user = await _repo.me();
        _status = AuthStatus.authenticated;
        _bindUser(_user!.userId);
      }
    } catch (_) {
      _status = AuthStatus.unauthenticated;
      _user = null;
    } finally {
      _isLoading = false;
      safeNotifyListeners();
    }
  }

  Future<bool> login({required String email, required String password}) async {
    _setLoading(true);
    try {
      _user = await _repo.login(email: email, password: password);
      _status = AuthStatus.authenticated;
      _errorMessage = null;
      _bindUser(_user!.userId);
      _setLoading(false);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _status = AuthStatus.unauthenticated;
      _setLoading(false);
      return false;
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required String fullName,
    String? studentId,
  }) async {
    _setLoading(true);
    try {
      await _repo.register(email: email, password: password, fullName: fullName, studentId: studentId);
      _errorMessage = null;
      _setLoading(false);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _setLoading(false);
      return false;
    }
  }

  Future<void> logout() async {
    await _repo.logout();
    _taskRepo?.setUserId(null);
    _stressRepo?.setUserId(null);
    _feedbackRepo?.setUserId(null);
    _dailyPlanRepo?.setUserId(null);
    _user = null;
    _status = AuthStatus.unauthenticated;
    safeNotifyListeners();
  }

  void _bindUser(String userId) {
    _taskRepo?.setUserId(userId);
    _stressRepo?.setUserId(userId);
    _feedbackRepo?.setUserId(userId);
    _dailyPlanRepo?.setUserId(userId);
    LocalDbService.instance.clearLegacyNullUserData();
    _syncService?.start(userId);
  }

  void clearError() {
    _errorMessage = null;
    safeNotifyListeners();
  }

  void _setLoading(bool v) {
    _isLoading = v;
    safeNotifyListeners();
  }
}
