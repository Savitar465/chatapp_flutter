import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/chat_message.dart';

class EventService {
  static Future<List<ChatMessage>> fetchEventsBySala(String salaId) async {
    final criteria = json.encode({
      "filter": {
        "property": "sala",
        "rule": "eq",
        "value": salaId
      }
    });
    final url = Uri.parse('http://192.168.1.21:3001/v1/eventos/search?criteria=' + Uri.encodeComponent(criteria));
    final response = await http.get(url, headers: {'accept': 'application/json'});
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final items = data['items'] as List<dynamic>;
      print('EventService: items from backend: ' + items.toString());
      final messages = items.map((item) => ChatMessage.fromMap(item)).toList();
      print('EventService: parsed messages count: ' + messages.length.toString());
      messages.removeWhere((msg) => msg.text.isEmpty); // Filter out empty messages
      print('EventService: after filtering empty, count: ' + messages.length.toString());
      messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      return messages;
    } else {
      throw Exception('Failed to fetch events');
    }
  }
}
