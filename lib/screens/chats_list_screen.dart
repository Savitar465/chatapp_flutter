import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/chat_bloc.dart';
import '../models/user.dart';
import 'chat_screen.dart';
import 'contacts_screen.dart';

class Conversation {
  final String id;
  final String name;
  final String lastMessage;
  final DateTime updatedAt;
  final int unread;

  Conversation({
    required this.id,
    required this.name,
    required this.lastMessage,
    required this.updatedAt,
    this.unread = 0,
  });
}

class ChatsListScreen extends StatelessWidget {
  final User currentUser;
  final String serverUrl;

  const ChatsListScreen({Key? key, required this.currentUser, required this.serverUrl}) : super(key: key);

  List<Conversation> _sampleConversations() {
    return [
      Conversation(
        id: 'user2',
        name: 'Alice',
        lastMessage: 'See you later!',
        updatedAt: DateTime.now().subtract(const Duration(minutes: 5)),
        unread: 1,
      ),
      Conversation(
        id: 'user3',
        name: 'Bob',
        lastMessage: 'Thanks for that.',
        updatedAt: DateTime.now().subtract(const Duration(hours: 2)),
        unread: 0,
      ),
      Conversation(
        id: 'user4',
        name: 'Charlie',
        lastMessage: 'Let\'s catch up tomorrow.',
        updatedAt: DateTime.now().subtract(const Duration(days: 1)),
        unread: 3,
      ),
    ];
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inDays >= 1) return '${diff.inDays}d';
    if (diff.inHours >= 1) return '${diff.inHours}h';
    if (diff.inMinutes >= 1) return '${diff.inMinutes}m';
    return 'now';
  }

  void _openChat(BuildContext context, String peerId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (_) => ChatBloc(serverUrl: serverUrl),
          child: ChatScreen(
            currentUserId: currentUser.username,
            peerId: peerId,
            serverUrl: serverUrl,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final conversations = _sampleConversations();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chats'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        actions: [
          IconButton(
            icon: const Icon(Icons.contacts),
            tooltip: 'Contacts',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const ContactsScreen()),
              );
            },
          ),
        ],
      ),
      body: ListView.separated(
        itemCount: conversations.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final c = conversations[index];
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: CircleAvatar(child: Text(c.name.substring(0, 1))),
            title: Text(c.name),
            subtitle: Text(c.lastMessage, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(_formatTime(c.updatedAt), style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                if (c.unread > 0) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(12)),
                    child: Text(c.unread.toString(), style: const TextStyle(color: Colors.white, fontSize: 12)),
                  )
                ]
              ],
            ),
            onTap: () => _openChat(context, c.id),
          );
        },
      ),
    );
  }
}
