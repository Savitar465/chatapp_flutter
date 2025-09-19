import 'package:equatable/equatable.dart';
import '../models/chat_message.dart';

enum ChatStatus { initial, loading, loaded }

class ChatState extends Equatable {
  final List<ChatMessage> messages;
  final ChatStatus status;

  const ChatState({this.messages = const [], this.status = ChatStatus.initial});

  ChatState copyWith({List<ChatMessage>? messages, ChatStatus? status}) {
    return ChatState(
      messages: messages ?? this.messages,
      status: status ?? this.status,
    );
  }

  @override
  List<Object?> get props => [messages, status];
}

