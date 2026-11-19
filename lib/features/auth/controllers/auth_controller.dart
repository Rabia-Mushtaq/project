import 'package:flutter/material.dart';
import '../../../core/utils/safe_notifier.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/auth_repository.dart';

class AuthController extends ChangeNotifier with SafeNotifier {
  final AuthRepository _repo;

  AuthController(this._repo);

  UserModel? get currentUser => _repo.currentUser;
  bool get isAuthenticated => _repo.isAuthenticated;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    safeNotifyListeners();

    try {
      await _repo.login(email, password);
      _isLoading = false;
      safeNotifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
      safeNotifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String role,
    String? studentId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    safeNotifyListeners();

    try {
      await _repo.register(
        name: name,
        email: email,
        role: role,
        studentId: studentId,
      );
      _isLoading = false;
      safeNotifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
      safeNotifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _repo.logout();
    safeNotifyListeners();
  }

  Future<void> continueAsGuest() async {
    _isLoading = true;
    safeNotifyListeners();
    await _repo.continueAsGuest();
    _isLoading = false;
    safeNotifyListeners();
  }

  Future<void> updateProfile(UserModel updated) async {
    await _repo.updateProfile(updated);
    safeNotifyListeners();
  }
}
