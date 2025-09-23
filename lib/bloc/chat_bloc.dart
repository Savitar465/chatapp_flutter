import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/chat_message.dart';
import '../services/event_service.dart';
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

    // Fetch message history from backend using salaId
    List<ChatMessage> history = [];
    try {
      history = await EventService.fetchEventsBySala(event.salaId);
    } catch (_) {}

    // connect to socket server (URL contains room/query parameters)
    String sala = event.salaId;

    await _socketService.connect("$serverUrl?room=$sala");

    // listen for incoming private messages
    _socketService.onPrivateMessage((data) {
      try {
        final msg = ChatMessage.fromMap(data);
        add(ReceivedMessage(msg));
      } catch (_) {}
    });

    emit(state.copyWith(status: ChatStatus.loaded, messages: history));
  }

  void _onSendMessage(SendMessage event, Emitter<ChatState> emit) {
    // Do NOT add to local state here (let the server echo handle it)
    // _socketService.sendPrivateMessage will send the message to the server
    _socketService.sendPrivateMessage(event.message.toMap());
  }

  void _onReceivedMessage(ReceivedMessage event, Emitter<ChatState> emit) {
    // Only add if not already present (by id or by unique content)
    final exists = state.messages.any((m) =>
      m.id == event.message.id ||
      (m.senderId == event.message.senderId &&
       m.text == event.message.text &&
       m.timestamp == event.message.timestamp)
    );
    if (!exists) {
      final updated = List<ChatMessage>.from(state.messages)..add(event.message);
      emit(state.copyWith(messages: updated));
    }
  }

  @override
  Future<void> close() {
    _socketService.dispose();
    return super.close();
  }
}
