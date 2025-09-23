import 'package:equatable/equatable.dart';

class ChatMessage extends Equatable {
  final String id;
  final String senderId;
  final String receiverId;
  final String salaId;
  final String text;
  final DateTime timestamp;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.salaId,
    required this.text,
    required this.timestamp,
  });

  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    // Defensive: handle missing/null fields and nested data
    final data = map['data'] is Map ? map['data'] : {};
    return ChatMessage(
      id: map['id']?.toString() ?? '',
      senderId: map['usuario']?.toString() ?? map['senderId']?.toString() ?? '',
      receiverId: map['receiverId']?.toString() ?? '',
      salaId: map['sala']?.toString() ?? map['salaId']?.toString() ?? '',
      text: data['contenido']?.toString() ?? map['text']?.toString() ?? map['mensaje']?.toString() ?? '',
      timestamp: map['fecCre'] != null
          ? DateTime.tryParse(map['fecCre'].toString()) ?? DateTime.now()
          : (map['timestamp'] != null ? DateTime.tryParse(map['timestamp'].toString()) ?? DateTime.now() : DateTime.now()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'usuario': senderId,
      'sala': salaId,
      'data': {
        'contenido': text,
        'media': [],
      },
      'fecCre': timestamp.toIso8601String(),
      'tipo': 'mensaje',
    };
  }

  @override
  List<Object?> get props => [id, senderId, receiverId, salaId, text, timestamp];
}
