import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../api/auth_service.dart';
import '../../food_catalog/services/food_api.dart' show ApiException, apiBaseUrl;
import '../models/consumption_log.dart';
import '../utils/intake_dates.dart';

/// Klien untuk endpoint DRF modul Daily Intake. Semua permintaan butuh token login.
class IntakeApi {
  IntakeApi(this._auth, {http.Client? client}) : _client = client ?? http.Client();

  final AuthService _auth;
  final http.Client _client;

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$apiBaseUrl/api/v1/intake/$path').replace(queryParameters: query);

  /// Catatan milik user yang login pada satu tanggal.
  Future<List<ConsumptionLog>> fetchLogs(DateTime date) async {
    final response = await _send(
      () => _client.get(_uri('', {'date': formatApiDate(date)}), headers: _auth.authHeaders),
    );
    final data = _decode(response) as List<dynamic>;
    return data
        .map((e) => ConsumptionLog.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  void close() => _client.close();

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    final http.Response response;
    try {
      response = await request().timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw ApiException('Server terlalu lama merespons. Coba lagi.');
    } on Exception {
      throw ApiException('Tidak dapat terhubung ke server. Periksa koneksi internet.');
    }

    if (response.statusCode == 401) {
      throw ApiException('Sesi login berakhir. Silakan login lagi.', statusCode: 401);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Gagal memuat catatan (kode ${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }
    return response;
  }

  dynamic _decode(http.Response response) {
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw ApiException('Respons server tidak valid.');
    }
  }
}
