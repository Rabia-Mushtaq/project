import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/user_model.dart';

class TokenStorage {
  final FlutterSecureStorage? _storage;
  final Map<String, String>? _memory;
  static const _accessKey = 'cognivoice_access_token';
  static const _refreshKey = 'cognivoice_refresh_token';
  static const _cachedUserKey = 'cognivoice_cached_user';

  TokenStorage({FlutterSecureStorage? storage, Map<String, String>? memory})
      : _storage = memory != null ? null : (storage ?? const FlutterSecureStorage()),
        _memory = memory;

  Future<void> saveTokens({required String accessToken, required String refreshToken}) async {
    await _write(_accessKey, accessToken);
    await _write(_refreshKey, refreshToken);
  }

  Future<String?> getAccessToken() => _read(_accessKey);
  Future<String?> getRefreshToken() => _read(_refreshKey);

  Future<void> saveCachedUser(UserModel user) async {
    await _write(_cachedUserKey, jsonEncode(user.toJson()));
  }

  Future<UserModel?> getCachedUser() async {
    final raw = await _read(_cachedUserKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return UserModel.fromJson(json);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearCachedUser() => _delete(_cachedUserKey);

  Future<void> clear() async {
    await _delete(_accessKey);
    await _delete(_refreshKey);
    await _delete(_cachedUserKey);
  }

  Future<void> _write(String key, String value) async {
    final mem = _memory;
    if (mem != null) { mem[key] = value; return; }
    await _storage!.write(key: key, value: value);
  }

  Future<String?> _read(String key) async {
    final mem = _memory;
    if (mem != null) return mem[key];
    return _storage!.read(key: key);
  }

  Future<void> _delete(String key) async {
    final mem = _memory;
    if (mem != null) { mem.remove(key); return; }
    await _storage!.delete(key: key);
  }
}
