import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/token_storage.dart';

class AuthRepository {
  final ApiService _api;
  final TokenStorage _tokenStorage;

  AuthRepository({ApiService? apiService, TokenStorage? tokenStorage})
      : _api = apiService ?? ApiService(),
        _tokenStorage = tokenStorage ?? TokenStorage();

  Future<UserModel> register({
    required String email,
    required String password,
    required String fullName,
    String role = 'user',
  }) async {
    final data = await _api.register(
      email: email, password: password, fullName: fullName, role: role,
    );
    return UserModel.fromJson(data);
  }

  Future<UserModel> login({required String email, required String password}) async {
    final data = await _api.login(email: email, password: password);
    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
    await _tokenStorage.saveCachedUser(user);
    return user;
  }

  Future<UserModel> me() async {
    final user = UserModel.fromJson(await _api.me());
    await _tokenStorage.saveCachedUser(user);
    return user;
  }

  Future<UserModel?> getCachedUser() => _tokenStorage.getCachedUser();

  Future<void> saveCachedUser(UserModel user) => _tokenStorage.saveCachedUser(user);

  Future<void> clearCachedUser() => _tokenStorage.clearCachedUser();

  Future<void> logout() => _api.logout();

  Future<bool> hasToken() async => (await _tokenStorage.getAccessToken()) != null;
}
