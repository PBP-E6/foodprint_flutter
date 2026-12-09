import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../api/auth_service.dart';
import '../../../api/endpoints.dart';
import '../../food_catalog/services/food_api.dart' show ApiException;
import '../models/eco_alternative.dart';

/// Error validasi dari server (HTTP 400), dikelompokkan per field form.
class EcoValidationException extends ApiException {
  EcoValidationException(this.fieldErrors)
    : super(
        fieldErrors.values.expand((e) => e).firstOrNull ?? 'Data tidak valid.',
        statusCode: 400,
      );

  final Map<String, List<String>> fieldErrors;
}

/// Klien untuk endpoint DRF modul Eco-Alternatives.
///
/// Daftar dan detail topik bisa dibaca tamu. Token tetap dikirim jika user
/// sudah login supaya server bisa mengisi has_upvoted dan can_edit.
class EcoApi {
  EcoApi(this._auth, {http.Client? client})
    : _client = client ?? http.Client();

  final AuthService _auth;
  final http.Client _client;

  /// Daftar topik. [query] mencari judul/isi/nama makanan, [sort] salah satu
  /// kunci [ecoSortChoices].
  Future<List<EcoAlternative>> fetchTopics({
    String query = '',
    String sort = 'latest',
  }) async {
    final uri = Uri.parse(Endpoints.ecoAlternatives).replace(
      queryParameters: {if (query.isNotEmpty) 'q': query, 'sort': sort},
    );
    final response = await _send(
      () => _client.get(uri, headers: _auth.authHeaders),
      action: 'memuat topik',
      // Daftar yang 404 berarti endpoint-nya belum dipasang di server.
      notFound: 'Forum Eco-Alternatives belum tersedia di server.',
    );
    final data = _decode(response);
    // Terima daftar biasa maupun format pagination DRF ({"results": [...]}).
    final list = data is Map<String, dynamic>
        ? data['results'] as List<dynamic>
        : data as List<dynamic>;
    return list
        .map((e) => EcoAlternative.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Detail topik beserta balasannya.
  Future<EcoAlternative> fetchTopic(int id) async {
    final response = await _send(
      () => _client.get(
        Uri.parse(Endpoints.ecoAlternative(id)),
        headers: _auth.authHeaders,
      ),
      action: 'memuat topik',
    );
    return EcoAlternative.fromJson(_decode(response) as Map<String, dynamic>);
  }

  Future<EcoAlternative> createTopic(EcoInput input) async {
    final response = await _send(
      () => _client.post(
        Uri.parse(Endpoints.ecoAlternatives),
        headers: _auth.authHeaders,
        body: jsonEncode(input.toJson()),
      ),
      action: 'menyimpan topik',
    );
    return EcoAlternative.fromJson(_decode(response) as Map<String, dynamic>);
  }

  Future<EcoAlternative> updateTopic(int id, EcoInput input) async {
    final response = await _send(
      () => _client.put(
        Uri.parse(Endpoints.ecoAlternative(id)),
        headers: _auth.authHeaders,
        body: jsonEncode(input.toJson()),
      ),
      action: 'menyimpan topik',
    );
    return EcoAlternative.fromJson(_decode(response) as Map<String, dynamic>);
  }

  Future<void> deleteTopic(int id) async {
    await _send(
      () => _client.delete(
        Uri.parse(Endpoints.ecoAlternative(id)),
        headers: _auth.authHeaders,
      ),
      action: 'menghapus topik',
    );
  }

  /// Memberi atau membatalkan upvote (toggle).
  Future<UpvoteResult> toggleUpvote(int id) async {
    final response = await _send(
      () => _client.post(
        Uri.parse(Endpoints.ecoUpvote(id)),
        headers: _auth.authHeaders,
      ),
      action: 'memberi upvote',
    );
    return UpvoteResult.fromJson(_decode(response) as Map<String, dynamic>);
  }

  Future<EcoReply> addReply(int topicId, String content) async {
    final response = await _send(
      () => _client.post(
        Uri.parse(Endpoints.ecoReplies(topicId)),
        headers: _auth.authHeaders,
        body: jsonEncode({'content': content}),
      ),
      action: 'mengirim balasan',
    );
    return EcoReply.fromJson(_decode(response) as Map<String, dynamic>);
  }

  Future<void> deleteReply(int topicId, int replyId) async {
    await _send(
      () => _client.delete(
        Uri.parse(Endpoints.ecoReply(topicId, replyId)),
        headers: _auth.authHeaders,
      ),
      action: 'menghapus balasan',
    );
  }

  void close() => _client.close();

  Future<http.Response> _send(
    Future<http.Response> Function() request, {
    required String action,
    String notFound = 'Topik tidak ditemukan.',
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

    final status = response.statusCode;
    if (status == 400) {
      final body = _decode(response);
      if (body is Map<String, dynamic>) {
        throw EcoValidationException({
          for (final entry in body.entries)
            entry.key: entry.value is List
                ? (entry.value as List).map((e) => '$e').toList()
                : ['${entry.value}'],
        });
      }
    }
    if (status == 401) {
      throw ApiException(
        'Kamu perlu login dulu untuk melakukan ini.',
        statusCode: 401,
      );
    }
    if (status == 403) {
      throw ApiException(
        'Kamu tidak punya izin untuk melakukan ini.',
        statusCode: 403,
      );
    }
    if (status == 404) {
      throw ApiException(notFound, statusCode: 404);
    }
    if (status < 200 || status >= 300) {
      throw ApiException('Gagal $action (kode $status).', statusCode: status);
    }
    return response;
  }

  dynamic _decode(http.Response response) {
    if (response.bodyBytes.isEmpty) return null;
    try {
      // utf8.decode agar huruf beraksen dan emoji tidak rusak.
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw ApiException('Respons server tidak valid.');
    }
  }
}
