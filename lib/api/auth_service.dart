import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'endpoints.dart';

class AuthService extends ChangeNotifier {
  String? _token;
  String? username;
  bool isStaff = false;

  bool get isLoggedIn => _token != null;

  Map<String, String> get authHeaders => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    if (_token != null) 'Authorization': 'Token $_token',
  };

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    _token = p.getString('token');
    username = p.getString('username');
    isStaff = p.getBool('is_staff') ?? false;
    notifyListeners();
  }

  /// null = sukses, selain itu pesan error.
  Future<String?> login(String user, String pass) async {
    try {
      final res = await http.post(
        Uri.parse(Endpoints.login),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': user, 'password': pass}),
      );
      if (res.statusCode == 200) {
        await _storeAuth(jsonDecode(res.body) as Map<String, dynamic>);
        return null;
      }
      if (res.statusCode == 400) return 'Username atau password salah.';
      return 'Login gagal (HTTP ${res.statusCode}).';
    } catch (_) {
      return 'Tidak dapat terhubung ke server.';
    }
  }

  Future<String?> register(
    String user,
    String password,
    String confirmation,
  ) async {
    try {
      final res = await http.post(
        Uri.parse(Endpoints.register),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': user,
          'password1': password,
          'password2': confirmation,
        }),
      );
      if (res.statusCode == 201) {
        await _storeAuth(jsonDecode(res.body) as Map<String, dynamic>);
        return null;
      }
      if (res.statusCode == 400) {
        final errors = jsonDecode(res.body) as Map<String, dynamic>;
        for (final value in errors.values) {
          if (value is List && value.isNotEmpty) return value.first.toString();
        }
      }
      return 'Pendaftaran gagal (HTTP ${res.statusCode}).';
    } catch (_) {
      return 'Tidak dapat terhubung ke server.';
    }
  }

  Future<void> _storeAuth(Map<String, dynamic> data) async {
    _token = data['token'] as String;
    username = data['username'] as String;
    isStaff = data['is_staff'] as bool? ?? false;
    final p = await SharedPreferences.getInstance();
    await p.setString('token', _token!);
    await p.setString('username', username!);
    await p.setBool('is_staff', isStaff);
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await http.post(Uri.parse(Endpoints.logout), headers: authHeaders);
    } catch (_) {}
    _token = null;
    username = null;
    isStaff = false;
    final p = await SharedPreferences.getInstance();
    await p.clear();
    notifyListeners();
  }
}
