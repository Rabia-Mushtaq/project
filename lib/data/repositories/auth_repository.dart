import '../mock/mock_users.dart';
import '../models/user_model.dart';

class AuthRepository {
  UserModel? _currentUser = mockUsers.first;

  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;

  Future<UserModel> login(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 350));
    final matched = mockUsers.firstWhere(
      (u) => u.email.toLowerCase() == email.toLowerCase().trim(),
      orElse: () => mockUsers.first,
    );
    _currentUser = matched;
    return matched;
  }

  Future<UserModel> register({
    required String name,
    required String email,
    required String role,
    String? studentId,
  }) async {
    await Future.delayed(const Duration(milliseconds: 400));
    final newUser = UserModel(
      userId: 'u_${DateTime.now().millisecondsSinceEpoch}',
      userName: name,
      email: email,
      role: role,
      studentId: studentId,
      avatarUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=200',
      createdAt: DateTime.now(),
    );
    _currentUser = newUser;
    return newUser;
  }

  Future<UserModel> continueAsGuest() async {
    await Future.delayed(const Duration(milliseconds: 150));
    final guest = UserModel(
      userId: 'guest_${DateTime.now().millisecondsSinceEpoch}',
      userName: 'Guest User',
      email: 'guest@cognivoice.local',
      role: 'Guest Mode',
      avatarUrl: '',
      createdAt: DateTime.now(),
    );
    _currentUser = guest;
    return guest;
  }

  Future<void> logout() async {
    await Future.delayed(const Duration(milliseconds: 200));
    _currentUser = null;
  }

  Future<UserModel> updateProfile(UserModel updated) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _currentUser = updated;
    return updated;
  }
}
