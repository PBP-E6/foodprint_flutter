import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../api/auth_service.dart';
import '../../food_catalog/services/food_api.dart'
    show ApiException, apiBaseUrl;
import '../models/consumption_log.dart';
import '../utils/intake_dates.dart';

/// Error validasi dari server (HTTP 400), dikelompokkan per field form.
class IntakeValidationException extends ApiException {
  IntakeValidationException(this.fieldErrors)
    : super(
        fieldErrors.values.expand((e) => e).firstOrNull ?? 'Data tidak valid.',
        statusCode: 400,
      );

  final Map<String, List<String>> fieldErrors;
}

/// Klien untuk endpoint DRF modul Daily Intake. Semua permintaan butuh token login.
class IntakeApi {
  IntakeApi(this._auth, {http.Client? client})
    : _client = client ?? http.Client();

  final AuthService _auth;
  final http.Client _client;

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$apiBaseUrl/api/v1/intake/$path')
          .replace(queryParameters: query);

  /// Catatan milik user yang login pada satu tanggal.
  Future<List<ConsumptionLog>> fetchLogs(DateTime date) async {
    final response = await _send(
      () => _client.get(
        _uri('', {'date': formatApiDate(date)}),
        headers: _auth.authHeaders,
      ),
      action: 'memuat catatan',
    );
    final data = _decode(response) as List<dynamic>;
    return data
        .map((e) => ConsumptionLog.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ConsumptionLog> createLog(LogInput input) async {
    final response = await _send(
      () => _client.post(
        _uri(''),
        headers: _auth.authHeaders,
        body: jsonEncode(input.toJson()),
      ),
      action: 'menyimpan catatan',
    );
    return ConsumptionLog.fromJson(_decode(response) as Map<String, dynamic>);
  }

  Future<ConsumptionLog> updateLog(int id, LogInput input) async {
    final response = await _send(
      () => _client.put(
        _uri('$id/'),
        headers: _auth.authHeaders,
        body: jsonEncode(input.toJson()),
      ),
      action: 'menyimpan catatan',
    );
    return ConsumptionLog.fromJson(_decode(response) as Map<String, dynamic>);
  }

  Future<void> deleteLog(int id) async {
    await _send(
      () => _client.delete(_uri('$id/'), headers: _auth.authHeaders),
      action: 'menghapus catatan',
    );
  }

  void close() => _client.close();

  Future<http.Response> _send(
    Future<http.Response> Function() request, {
    required String action,
  }) async {
    final http.Response response;
    try {
      response = await request().timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw ApiException('Server terlalu lama merespons. Coba lagi.');
    } on Exception {
      throw ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet.',
      );
    }

    if (response.statusCode == 400) {
      final body = _decode(response);
      if (body is Map<String, dynamic>) {
        throw IntakeValidationException({
          for (final entry in body.entries)
            entry.key: entry.value is List
                ? (entry.value as List).map((e) => '$e').toList()
                : ['${entry.value}'],
        });
      }
    }
    if (response.statusCode == 401) {
      throw ApiException(
        'Sesi login berakhir. Silakan login lagi.',
        statusCode: 401,
      );
    }
    if (response.statusCode == 404) {
      throw ApiException('Catatan tidak ditemukan.', statusCode: 404);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Gagal $action (kode ${response.statusCode}).',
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
