import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../api/endpoints.dart';

class CarbonGoalsApi {
  Future<Map<String, dynamic>> fetchSummary(Map<String, String> headers) async {
    final response = await http
        .get(Uri.parse(Endpoints.goals), headers: headers)
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception('Could not load carbon goals (${response.statusCode}).');
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }
}
