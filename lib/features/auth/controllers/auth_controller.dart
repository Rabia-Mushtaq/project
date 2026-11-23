import 'package:flutter/material.dart';
import '../../../core/utils/safe_notifier.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/auth_repository.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthController extends ChangeNotifier with SafeNotifier {
  final AuthRepository _repo;
  AuthStatus _status = AuthStatus.unknown;
  UserModel? _user;
  String? _errorMessage;
  bool _isLoading = false;

  AuthController(this._repo);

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
    _user = null;
    _status = AuthStatus.unauthenticated;
    safeNotifyListeners();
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
