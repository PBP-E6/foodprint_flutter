import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../api/auth_service.dart';
import 'food_api.dart'; // apiBaseUrl

class FoodAdminException implements Exception {
  FoodAdminException(this.message);
  final String message;
  @override
  String toString() => message;
}

class AgribalyseResult {
  AgribalyseResult({
    required this.nameFr,
    required this.carbonPerKg,
    required this.alreadyImported,
  });
  final String nameFr;
  final double carbonPerKg;
  final bool alreadyImported;
}

class FoodAdminApi {
  FoodAdminApi(this._auth);
  final AuthService _auth;

  static final _list = '$apiBaseUrl/api/v1/foods/';

  Never _fail(http.Response res) {
    if (res.statusCode == 401) {
      throw FoodAdminException('Sesi habis. Silakan login ulang.');
    }
    if (res.statusCode == 403) {
      throw FoodAdminException('Hanya admin yang boleh mengubah data makanan.');
    }
    try {
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      if (data is Map) {
        final text = data.entries
            .map((e) {
              final v = e.value is List ? (e.value as List).join(' ') : e.value;
              return e.key == 'detail' ? '$v' : '${e.key}: $v';
            })
            .join('\n');
        if (text.isNotEmpty) throw FoodAdminException(text);
      }
    } on FoodAdminException {
      rethrow;
    } catch (_) {}
    throw FoodAdminException('Permintaan gagal (HTTP ${res.statusCode}).');
  }

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run().timeout(const Duration(seconds: 20));
    } on FoodAdminException {
      rethrow;
    } catch (_) {
      throw FoodAdminException('Tidak dapat terhubung ke server.');
    }
  }

  Future<List<AgribalyseResult>> searchAgribalyse(String q) => _guard(() async {
        final uri = Uri.parse('${_list}import-search/')
            .replace(queryParameters: {'q': q});
        final res = await http.get(uri, headers: _auth.authHeaders);
        if (res.statusCode != 200) _fail(res);
        final results =
            (jsonDecode(utf8.decode(res.bodyBytes))['results'] as List);
        return results.map((r) {
          // ASUMSI: kunci emisi di agribalyse.py (lihat catatan di bawah).
          final raw = r['carbon_per_kg'] ?? r['emission'] ?? r['ef'] ?? 0;
          return AgribalyseResult(
            nameFr: r['name_fr'].toString(),
            carbonPerKg: double.tryParse(raw.toString()) ?? 0,
            alreadyImported: r['already_imported'] == true,
          );
        }).toList();
      });

  Future<void> create(Map<String, dynamic> payload) => _guard(() async {
        final res = await http.post(Uri.parse(_list),
            headers: _auth.authHeaders, body: jsonEncode(payload));
        if (res.statusCode != 201) _fail(res);
      });

  Future<void> update(int id, Map<String, dynamic> payload) => _guard(() async {
        final res = await http.patch(Uri.parse('$_list$id/'),
            headers: _auth.authHeaders, body: jsonEncode(payload));
        if (res.statusCode != 200) _fail(res);
      });

  Future<void> delete(int id) => _guard(() async {
        final res = await http.delete(Uri.parse('$_list$id/'),
            headers: _auth.authHeaders);
        if (res.statusCode != 204) _fail(res); // 409 = dipakai fitur lain
      });
}