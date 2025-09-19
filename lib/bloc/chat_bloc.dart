import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/chat_message.dart';
import '../services/socket_service.dart';
import 'chat_event.dart';
import 'chat_state.dart';

class ChatBloc extends Bloc<ChatEvent, ChatState> {
  final SocketService _socketService = SocketService();
  final String serverUrl;

  ChatBloc({required this.serverUrl}) : super(const ChatState()) {
    on<LoadChat>(_onLoadChat);
    on<SendMessage>(_onSendMessage);
    on<ReceivedMessage>(_onReceivedMessage);
  }

  Future<void> _onLoadChat(LoadChat event, Emitter<ChatState> emit) async {
    emit(state.copyWith(status: ChatStatus.loading));

    // connect to socket server (URL contains room/query parameters)
    // include an initial 'mensaje' param with usuario and sala so server receives it on connect
    String sala = event.peerId;
    try {
      final uri = Uri.parse(serverUrl);
      sala = uri.queryParameters['room'] ?? uri.queryParameters['sala'] ?? event.peerId;
    } catch (_) {}

    final mensaje = {
      'usuario': event.userId,
      'tipo': 'connect',
      'sala': sala,
      'usuAudit': 'origin',
    };

    await _socketService.connect(serverUrl, mensaje: mensaje);

    // listen for incoming private messages
    _socketService.onPrivateMessage((data) {
      try {
        final msg = ChatMessage.fromMap(data);
        add(ReceivedMessage(msg));
      } catch (_) {}
    });

    // For now, no message history is loaded from server; set loaded.
    emit(state.copyWith(status: ChatStatus.loaded));
  }

  void _onSendMessage(SendMessage event, Emitter<ChatState> emit) {
    // optimistic UI update: add to local state
    final updated = List<ChatMessage>.from(state.messages)..add(event.message);
    emit(state.copyWith(messages: updated));

    // send via socket
    _socketService.sendPrivateMessage(event.message.toMap());
  }

  void _onReceivedMessage(ReceivedMessage event, Emitter<ChatState> emit) {
    final updated = List<ChatMessage>.from(state.messages)..add(event.message);
    emit(state.copyWith(messages: updated));
  }

  @override
  Future<void> close() {
    _socketService.dispose();
    return super.close();
  }
}
