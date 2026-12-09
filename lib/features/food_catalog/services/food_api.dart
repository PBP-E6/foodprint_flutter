import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/food_item.dart';

import 'package:foodprint_flutter/api/endpoints.dart';

final String apiBaseUrl = Endpoints.baseUrl;

/// Kesalahan yang aman ditampilkan ke pengguna.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Klien untuk endpoint DRF modul Food Catalog (baca, publik).
class FoodApi {
  FoodApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<FoodPage> fetchFoods({
    String query = '',
    String category = '',
    int page = 1,
    int pageSize = 12,
  }) async {
    final uri = Uri.parse('$apiBaseUrl/api/v1/foods/').replace(
      queryParameters: {
        if (query.isNotEmpty) 'q': query,
        if (category.isNotEmpty) 'category': category,
        'page': '$page',
        'page_size': '$pageSize',
      },
    );
    final data = await _getJson(uri) as Map<String, dynamic>;
    final results = (data['results'] as List<dynamic>)
        .map((e) => FoodItem.fromJson(e as Map<String, dynamic>))
        .toList();
    return FoodPage(
      items: results,
      count: data['count'] as int,
      hasNext: data['next'] != null,
    );
  }

  Future<List<FoodCategory>> fetchCategories() async {
    final uri = Uri.parse('$apiBaseUrl/api/v1/foods/categories/');
    final data = await _getJson(uri) as List<dynamic>;
    return data
        .map((e) => FoodCategory.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  void close() => _client.close();

  Future<dynamic> _getJson(Uri uri) async {
    final http.Response response;
    try {
      response = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw ApiException('Server terlalu lama merespons. Coba lagi.');
    } on Exception {
      throw ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Gagal memuat data (kode ${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }
    try {
      // utf8.decode agar huruf beraksen (é, ê, ç) tidak rusak.
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw ApiException('Respons server tidak valid.');
    }
  }
}
