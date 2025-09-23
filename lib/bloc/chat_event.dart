import 'package:equatable/equatable.dart';
import '../models/chat_message.dart';

abstract class ChatEvent extends Equatable {
  const ChatEvent();

  @override
  List<Object?> get props => [];
}

class LoadChat extends ChatEvent {
  final String userId;
  final String peerId;
  final String salaId;

  const LoadChat({required this.userId, required this.peerId, required this.salaId});

  @override
  List<Object?> get props => [userId, peerId, salaId];
}

class SendMessage extends ChatEvent {
  final ChatMessage message;

  const SendMessage(this.message);

  @override
  List<Object?> get props => [message];
}

class ReceivedMessage extends ChatEvent {
  final ChatMessage message;

  const ReceivedMessage(this.message);

  @override
  List<Object?> get props => [message];
}
