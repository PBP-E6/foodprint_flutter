import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:foodprint_flutter/api/endpoints.dart';
import 'package:foodprint_flutter/features/food_catalog/models/food_item.dart';

import '../models/custom_meal.dart';
import '../models/meal_draft.dart';
import 'custom_meal_repository.dart';

class HttpCustomMealRepository implements CustomMealRepository {
  HttpCustomMealRepository({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;
  static const _timeout = Duration(seconds: 20);

  Future<Map<String, String>> _getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Token $token',
    };
  }

  Future<http.Response> _send(Future<http.Response> Function() call) async {
    try {
      return await call().timeout(_timeout);
    } on TimeoutException {
      throw const MealApiException('Server terlalu lama merespons. Coba lagi.');
    } on http.ClientException {
      throw const MealApiException(
        'Koneksi bermasalah. Periksa internetmu lalu coba lagi.',
      );
    }
  }

  dynamic _decode(http.Response res) {
    if (res.bodyBytes.isEmpty) return null;

    try {
      return jsonDecode(utf8.decode(res.bodyBytes));
    } on FormatException {
      return null; 
    }
  }

  dynamic _check(http.Response res) {
    final body = _decode(res);
    final code = res.statusCode;

    if (code >= 200 && code < 300) return body;

    switch (code) {
      case 400:
        final messages = _flatten(body).toSet().toList();
        throw MealValidationException(
          messages.isEmpty ? ['Data yang dikirim tidak valid.'] : messages,
        );

      case 401:
        throw const MealApiException('Silakan login terlebih dahulu.', 401);

      case 403:
        throw MealApiException(
          _detail(body) ?? 'Kamu tidak memiliki izin untuk melakukan ini.',
          403,
        );

      case 404:
        throw const MealApiException('Paket tidak ditemukan.', 404);

      default:
        throw MealApiException(
          'Server bermasalah ($code). Coba lagi nanti.',
          code,
        );
    }
  }

  String? _detail(dynamic body) =>
      body is Map && body['detail'] is String ? body['detail'] as String : null;

  List<dynamic> _asList(dynamic body) {
    if (body is List) return body;

    if (body is Map && body['results'] is List) {
      return body['results'] as List;
    }

    return const [];
  }

  static const _fieldLabels = <String, String>{
    'name': 'Nama paket',
    'description': 'Deskripsi',
    'image_url': 'Link gambar',
    'is_public': 'Bagikan',
  };

  /// Meratakan error validasi DRF menjadi daftar kalimat. Contoh bentuknya:
  /// {"name": ["..."]}, {"items": [{"quantity_grams": ["..."]}, {}]}, {"detail": "..."}.
  List<String> _flatten(dynamic d, [String? label]) {
    if (d is String) {
      return [label == null ? d : '$label: $d'];
    }

    if (d is List) {
      final out = <String>[];

      for (var i = 0; i < d.length; i++) {
        final e = d[i];

        if (e is Map) {
          if (e.isNotEmpty) {
            out.addAll(_flatten(e, 'Bahan ${i + 1}'));
          }
        } else {
          out.addAll(_flatten(e, label));
        }
      }

      return out;
    }

    if (d is Map) {
      final out = <String>[];

      d.forEach((k, v) {
        out.addAll(_flatten(v, label ?? _fieldLabels[k]));
      });

      return out;
    }

    return const [];
  }

  @override
  Future<List<CustomMeal>> fetchMeals({
    String q = '',
    String scope = 'all',
    String level = '',
  }) async {
    final params = <String, String>{
      if (q.isNotEmpty) 'q': q,
      if (scope != 'all') 'scope': scope,
      if (level.isNotEmpty) 'level': level,
    };

    final uri = Uri.parse(
      Endpoints.customMeals,
    ).replace(queryParameters: params.isEmpty ? null : params);

    final headers = await _getHeaders();
    final body = _check(await _send(() => _client.get(uri, headers: headers)));

    return _asList(body)
        .map((e) => CustomMeal.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<CustomMeal> fetchMeal(int id) async {
    final uri = Uri.parse(Endpoints.customMeal(id));
    final headers = await _getHeaders();

    final body = _check(await _send(() => _client.get(uri, headers: headers)));

    if (body is! Map) {
      throw const MealApiException('Respons server tidak dikenali.');
    }

    return CustomMeal.fromJson(Map<String, dynamic>.from(body));
  }

  @override
  Future<List<FoodItem>> fetchFoods() async {
    final headers = await _getHeaders(); // sekali saja, dipakai semua halaman
    final out = <FoodItem>[];
    String? nextUrl = Endpoints.foods;
    var guard = 0;

    while (nextUrl != null && guard++ < 30) {
      final uri = Uri.parse(nextUrl);

      final body = _check(
        await _send(() => _client.get(uri, headers: headers)),
      );

      out.addAll(
        _asList(body).map(
          (e) => FoodItem.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      );

      // Kalau katalog berpaginasi DRF, ikuti link "next".
      final next = body is Map ? body['next'] : null;

      if (next is String && next.isNotEmpty) {
        nextUrl = Endpoints.baseUrl.startsWith('https')
            ? next.replaceFirst('http://', 'https://')
            : next;
      } else {
        nextUrl = null;
      }
    }

    return out;
  }

  @override
  Future<String> saveMeal(MealDraft draft, {int? id}) async {
    final payload = jsonEncode({
      'name': draft.name.trim(),
      'description': draft.description.trim(),
      'image_url': draft.imageUrl.trim(),
      'is_public': draft.isPublic,
      'items': [
        for (final it in draft.items)
          {'food': it.foodId, 'quantity_grams': it.grams},
      ],
    });

    final headers = await _getHeaders();
    final http.Response res;

    if (id == null) {
      final uri = Uri.parse(Endpoints.customMeals);

      res = await _send(
        () => _client.post(uri, headers: headers, body: payload),
      );
    } else {
      final uri = Uri.parse(Endpoints.customMeal(id));

      res = await _send(
        () => _client.put(uri, headers: headers, body: payload),
      );
    }

    final body = _check(res);
    final name = (body is Map ? body['name'] : null) ?? draft.name.trim();

    return id == null
        ? 'Paket "$name" berhasil dibuat.'
        : 'Paket "$name" berhasil diperbarui.';
  }

  @override
  Future<bool> setPublic(int id, bool value) async {
    final uri = Uri.parse(Endpoints.customMeal(id));
    final headers = await _getHeaders();

    final body = _check(
      await _send(
        () => _client.patch(
          uri,
          headers: headers,
          body: jsonEncode({'is_public': value}),
        ),
      ),
    );

    return (body is Map ? body['is_public'] as bool? : null) ?? value;
  }

  @override
  Future<void> deleteMeal(int id) async {
    final uri = Uri.parse(Endpoints.customMeal(id));
    final headers = await _getHeaders();

    _check(await _send(() => _client.delete(uri, headers: headers)));
  }
}