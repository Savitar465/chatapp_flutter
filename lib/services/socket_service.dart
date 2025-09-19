import 'dart:async';
import 'dart:convert';

import 'package:socket_io_client/socket_io_client.dart' as IO;

typedef MessageHandler = void Function(Map<String, dynamic> message);

class SocketService {
  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;
  SocketService._internal();

  IO.Socket? _socket;
  MessageHandler? _handler;
  String? _initialSala;

  /// Connect to a Socket.IO server. If [mensaje] is provided it will be JSON-encoded
  /// and added as a query parameter named 'mensaje' along with existing query params.
  Future<void> connect(String url, {Map<String, dynamic>? mensaje}) async {
    if (_socket != null && _socket!.connected) return;

    try {
      final uri = Uri.parse(url);
      final base = '${uri.scheme}://${uri.host}${uri.hasPort ? ':${uri.port}' : ''}${uri.path}';

      // Merge existing query params with mensaje if provided
      final Map<String, dynamic> query = {};
      uri.queryParameters.forEach((k, v) => query[k] = v);
      if (mensaje != null) {
        query['mensaje'] = jsonEncode(mensaje);
        // capture initial sala if provided
        try {
          if (mensaje['sala'] != null) _initialSala = mensaje['sala'].toString();
        } catch (_) {}
      } else {
        // try to read 'room' or 'sala' from URL query params
        try {
          _initialSala = uri.queryParameters['room'] ?? uri.queryParameters['sala'];
        } catch (_) {}
      }

      _socket = IO.io(
        base,
        IO.OptionBuilder()
            .setTransports(['websocket'])
            .enableForceNew()
            .setQuery(query)
            .build(),
      );

      _socket?.on('connect', (_) {
        // connected
        // send initial mensaje event as well to ensure server receives it (some servers prefer event payloads)
        try {
          if (mensaje != null) {
            _socket?.emit('mensaje', mensaje);
          }
        } catch (_) {}
      });

      _socket?.on('disconnect', (_) {
        // disconnected
      });

      // Listen to any incoming event and try to map payloads to messages
      _socket?.onAny((event, data) {
        try {
          Map<String, dynamic>? parsed;
          if (data is String) {
            final p = jsonDecode(data);
            if (p is Map<String, dynamic>) parsed = p;
          } else if (data is Map) {
            parsed = Map<String, dynamic>.from(data);
          }

          if (parsed != null) {
            final mapped = _mapServerMessageToClient(parsed);
            if (_handler != null) _handler!(mapped);
          }
        } catch (_) {}
      });
    } catch (e) {
      // connection failed
    }
  }

  void onPrivateMessage(MessageHandler handler) {
    _handler = handler;
  }

  void sendPrivateMessage(Map<String, dynamic> message) {
    if (_socket == null) return;

    // determine sala: prefer message.receiverId if it's a valid 24-hex ObjectId, otherwise fall back to initial sala
    String sala = '';
    final recv = (message['receiverId'] ?? '').toString();
    final objectIdRegex = RegExp(r'^[0-9a-fA-F]{24}\$');
    if (objectIdRegex.hasMatch(recv)) {
      sala = recv;
    } else if (_initialSala != null && objectIdRegex.hasMatch(_initialSala!)) {
      sala = _initialSala!;
      print('sendPrivateMessage: receiverId invalid, using initial sala: $sala');
    } else {
      // fallback to raw receiverId (server may accept non-ObjectId rooms)
      sala = recv;
    }

    final payload = {
      'usuario': message['senderId'] ?? '',
      'tipo': 'mensaje',
      'data': {
        'contenido': message['text'] ?? '',
        'media': message['media'] ?? [],
      },
      'sala': sala,
      'usuariosMencionados': message['usuariosMencionados'] ?? [message['receiverId']],
      'usuAudit': message['usuAudit'] ?? 'origin',
    };

    print(payload.toString());
    try {
      _socket?.emit('mensaje', payload);
    } catch (_) {}
  }

  Map<String, dynamic> _mapServerMessageToClient(Map<String, dynamic> raw) {
    final senderId = raw['usuario']?.toString() ?? '';
    String receiverId = '';

    if (raw['usuariosMencionados'] is List) {
      final List users = raw['usuariosMencionados'];
      receiverId = users.firstWhere((u) => u.toString() != senderId, orElse: () => '')?.toString() ?? '';
    }

    if (receiverId.isEmpty) {
      receiverId = raw['sala']?.toString() ?? '';
    }

    final content = raw['data'] is Map ? (raw['data']['contenido']?.toString() ?? '') : '';

    final id = raw['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString();
    final timestamp = raw['timestamp']?.toString() ?? DateTime.now().toIso8601String();

    return {
      'id': id,
      'senderId': senderId,
      'receiverId': receiverId,
      'text': content,
      'timestamp': timestamp,
    };
  }

  void dispose() {
    try {
      _socket?.disconnect();
    } catch (_) {}
    _socket = null;
    _handler = null;
  }
}
