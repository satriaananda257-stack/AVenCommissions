import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'storage_service.dart';

class AuthUser {
  final int id;
  final String username;
  final String email;
  final String role;
  final String? profilePicture;
  final String token;

  AuthUser({
    required this.id,
    required this.username,
    required this.email,
    required this.role,
    this.profilePicture,
    required this.token,
  });
}

class AuthService {
  static String get _base {
    if (kIsWeb) return 'http://localhost:5000/api/v1';
    return 'https://xkfmgs8d-5000.asse.devtunnels.ms/api/v1';
  }

  static Map<String, String> get _baseHeaders => kIsWeb
      ? {'Content-Type': 'application/json'}
      : {'Content-Type': 'application/json', 'X-Tunnel-Skip-Browser-Session': 'true'};

  static Map<String, String> _authHeaders(String token) => kIsWeb
      ? {'Authorization': 'Bearer $token'}
      : {'Authorization': 'Bearer $token', 'X-Tunnel-Skip-Browser-Session': 'true'};

  // Singleton user state
  static AuthUser? currentUser;
  static final List<VoidCallback> _listeners = [];

  static void addListener(VoidCallback cb) => _listeners.add(cb);
  static void removeListener(VoidCallback cb) => _listeners.remove(cb);
  static void _notify() {
    for (final cb in _listeners) {
      cb();
    }
  }

  static bool get isLoggedIn => currentUser != null;

  static Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final res = await http.post(
        Uri.parse('$_base/auth/login'),
        headers: _baseHeaders,
        body: jsonEncode({'email': email, 'password': password}),
      ).timeout(const Duration(seconds: 10));

      final data = jsonDecode(res.body) as Map<String, dynamic>;

      if (res.statusCode == 200 && data['success'] == true) {
        final user = data['data']['user'] as Map<String, dynamic>;
        final token = data['data']['token'] as String;

        await StorageService.setToken(token);
        await StorageService.setUserId(user['id'] as int);

        currentUser = AuthUser(
          id: user['id'] as int,
          username: user['username'] as String,
          email: user['email'] as String,
          role: user['role'] as String,
          profilePicture: user['profilePicture'] as String?,
          token: token,
        );
        _notify();
        return {'success': true};
      }

      return {'success': false, 'message': data['message'] ?? 'Login gagal'};
    } catch (e) {
      return {'success': false, 'message': 'Tidak dapat terhubung ke server'};
    }
  }

  static Future<Map<String, dynamic>> register(
      String username, String email, String password) async {
    try {
      final res = await http.post(
        Uri.parse('$_base/auth/register'),
        headers: _baseHeaders,
        body: jsonEncode({'username': username, 'email': email, 'password': password}),
      ).timeout(const Duration(seconds: 10));

      final data = jsonDecode(res.body) as Map<String, dynamic>;

      if (res.statusCode == 201 && data['success'] == true) {
        // Auto login after register
        return await login(email, password);
      }

      return {'success': false, 'message': data['message'] ?? 'Register gagal'};
    } catch (e) {
      return {'success': false, 'message': 'Tidak dapat terhubung ke server'};
    }
  }

  static Future<void> logout() async {
    await StorageService.clear();
    currentUser = null;
    _notify();
  }

  static Future<void> tryAutoLogin() async {
    final token = await StorageService.getToken();
    if (token == null) return;

    try {
      final res = await http.get(
        Uri.parse('$_base/users/me'),
        headers: _authHeaders(token),
      ).timeout(const Duration(seconds: 5));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final user = data['data']['user'] as Map<String, dynamic>;

        currentUser = AuthUser(
          id: user['id'] as int,
          username: user['username'] as String,
          email: user['email'] as String,
          role: user['role'] as String,
          profilePicture: user['profilePicture'] as String?,
          token: token,
        );
        _notify();
      } else {
        await StorageService.clear();
      }
    } catch (_) {}
  }
}

typedef VoidCallback = void Function();






