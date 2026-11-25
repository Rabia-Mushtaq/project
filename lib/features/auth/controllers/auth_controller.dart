import 'package:flutter/material.dart';
import '../../../core/utils/safe_notifier.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/daily_plan_repository.dart';
import '../../../data/repositories/feedback_repository.dart';
import '../../../data/repositories/stress_repository.dart';
import '../../../data/repositories/task_repository.dart';
import '../../../data/services/api_service.dart';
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
  bool _isOfflineSession = false;

  AuthController(this._repo, {TaskRepository? taskRepository, StressRepository? stressRepository, FeedbackRepository? feedbackRepository, DailyPlanRepository? dailyPlanRepository, SyncService? syncService})
      : _taskRepo = taskRepository, _stressRepo = stressRepository, _feedbackRepo = feedbackRepository, _dailyPlanRepo = dailyPlanRepository, _syncService = syncService; // ignore: prefer_initializing_formals

  AuthStatus get status => _status;
  UserModel? get user => _user;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isOfflineSession => _isOfflineSession;

  Future<void> restoreSession() async {
    _isLoading = true;
    safeNotifyListeners();
    try {
      if (!await _repo.hasToken()) {
        _status = AuthStatus.unauthenticated;
        _user = null;
        _isOfflineSession = false;
      } else {
        try {
          _user = await _repo.me();
          _status = AuthStatus.authenticated;
          _isOfflineSession = false;
          _errorMessage = null;
          _bindUser(_user!.userId);
        } catch (e) {
          if (_isAuthFailure(e)) {
            await _repo.logout();
            await _repo.clearCachedUser();
            _status = AuthStatus.unauthenticated;
            _user = null;
            _isOfflineSession = false;
          } else {
            final cached = await _repo.getCachedUser();
            if (cached != null) {
              _user = cached;
              _status = AuthStatus.authenticated;
              _isOfflineSession = true;
              _errorMessage = 'Offline mode: showing locally saved data.';
              _bindUser(cached.userId);
            } else {
              _status = AuthStatus.unauthenticated;
              _user = null;
              _isOfflineSession = false;
            }
          }
        }
      }
    } catch (_) {
      _status = AuthStatus.unauthenticated;
      _user = null;
      _isOfflineSession = false;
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
      _isOfflineSession = false;
      _errorMessage = null;
      _bindUser(_user!.userId);
      _setLoading(false);
      return true;
    } catch (e) {
      _errorMessage = _friendlyError(e, fallback: 'Login failed');
      _status = AuthStatus.unauthenticated;
      _isOfflineSession = false;
      _setLoading(false);
      return false;
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required String fullName,
  }) async {
    _setLoading(true);
    try {
      await _repo.register(email: email, password: password, fullName: fullName);
      _errorMessage = null;
      _setLoading(false);
      return true;
    } catch (e) {
      _errorMessage = _friendlyError(e, fallback: 'Registration failed');
      _setLoading(false);
      return false;
    }
  }

  Future<void> logout() async {
    await _repo.logout();
    await _repo.clearCachedUser();
    _taskRepo?.setUserId(null);
    _stressRepo?.setUserId(null);
    _feedbackRepo?.setUserId(null);
    _dailyPlanRepo?.setUserId(null);
    _syncService?.dispose();
    _user = null;
    _status = AuthStatus.unauthenticated;
    _isOfflineSession = false;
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

  bool _isAuthFailure(Object e) {
    if (e is ApiException) return e.isAuthError;
    return false;
  }

  String _friendlyError(Object e, {required String fallback}) {
    if (e is NetworkException) {
      return 'Backend unavailable. Check your connection and try again.';
    }
    final msg = e.toString().replaceFirst('Exception: ', '').trim();
    return msg.isEmpty ? fallback : msg;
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
