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

  Future<Map<String, dynamic>> saveGoal(
    Map<String, String> headers,
    String target,
  ) async {
    final response = await http
        .put(
          Uri.parse(Endpoints.goals),
          headers: headers,
          body: jsonEncode({'target_emissions': target}),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Could not save carbon goal (${response.statusCode}).');
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<void> deleteGoal(Map<String, String> headers) async {
    final response = await http
        .delete(Uri.parse(Endpoints.goals), headers: headers)
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 204) {
      throw Exception('Could not delete carbon goal (${response.statusCode}).');
    }
  }
}
