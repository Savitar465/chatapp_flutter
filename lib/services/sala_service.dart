import 'dart:convert';
import 'package:http/http.dart' as http;

class SalaService {
  static const String baseUrl = 'http://192.168.1.21:3001/v1/salas';

  // Fetch all salas where the user participates (using 'in' rule and userId as string)
  static Future<List<dynamic>> fetchUserSalas(String userId) async {
    final criteria = json.encode({
      "filter": {
        "property": "usuarios",
        "rule": "in",
        "value": userId
      }
    });
    final url = Uri.parse('$baseUrl/search?criteria=' + Uri.encodeComponent(criteria));
    final response = await http.get(url, headers: {'accept': 'application/json'});
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return data['items'] ?? [];
    } else {
      throw Exception('Failed to fetch salas');
    }
  }

  // Create a new sala
  static Future<Map<String, dynamic>> createSala({
    required String usuAudit,
    required List<String> usuarios,
  }) async {
    final url = Uri.parse(baseUrl);
    final response = await http.post(
      url,
      headers: {
        'accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: json.encode({
        'usuAudit': usuAudit,
        'usuarios': usuarios,
      }),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to create sala');
    }
  }

  // Find a sala with exactly these users
  static Future<Map<String, dynamic>?> findSalaWithUsers(List<String> userIds) async {
    final criteria = json.encode({
      "filter": {
        "property": "usuarios",
        "rule": "in",
        "value": userIds.join(",").toString()
      }
    });
    final url = Uri.parse('$baseUrl/search?criteria=' + Uri.encodeComponent(criteria));
    final response = await http.get(url, headers: {'accept': 'application/json'});
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final items = data['items'] ?? [];
      // Find a sala with exactly the same users
      for (final sala in items) {
        final salaUsers = List<String>.from(sala['usuarios'] ?? []);
        if (salaUsers.length == userIds.length && salaUsers.toSet().containsAll(userIds)) {
          return sala;
        }
      }
      return null;
    } else {
      throw Exception('Failed to search salas');
    }
  }
}
