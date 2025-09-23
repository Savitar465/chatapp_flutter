import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../bloc/chat_bloc.dart';
import '../models/user.dart';
import '../services/sala_service.dart';
import 'chat_screen.dart';
import 'contacts_screen.dart';

class ChatsListScreen extends StatefulWidget {
  final User currentUser;
  final String serverUrl;

  const ChatsListScreen({super.key, required this.currentUser, required this.serverUrl});

  @override
  State<ChatsListScreen> createState() => _ChatsListScreenState();
}

class _ChatsListScreenState extends State<ChatsListScreen> {
  late Future<List<dynamic>> _salasFuture;
  late Future<Map<String, String>> _userIdToUsernameFuture;

  @override
  void initState() {
    super.initState();
    _salasFuture = SalaService.fetchUserSalas(widget.currentUser.id);
    _userIdToUsernameFuture = _fetchUserIdToUsernameMap();
  }

  Future<Map<String, String>> _fetchUserIdToUsernameMap() async {
    final response = await http.get(
      Uri.parse('http://192.168.1.21:3001/v1/usuarios/search?criteria=%7B%7D'),
      headers: {'accept': 'application/json'},
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final items = data['items'] as List<dynamic>;
      return {for (var u in items) u['id']: u['username']};
    } else {
      throw Exception('Failed to load users');
    }
  }

  void _openChat(String salaId, String peerUsername) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (_) => ChatBloc(serverUrl: widget.serverUrl),
          child: ChatScreen(
            currentUserId: widget.currentUser.id,
            peerId: peerUsername,
            serverUrl: widget.serverUrl,
            salaId: salaId,
          ),
        ),
      ),
    );
  }

  void _reloadSalas() {
    setState(() {
      _salasFuture = SalaService.fetchUserSalas(widget.currentUser.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chats'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Reload',
            onPressed: _reloadSalas,
          ),
          IconButton(
            icon: const Icon(Icons.contacts),
            tooltip: 'Contacts',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => ContactsScreen(currentUser: widget.currentUser),
                ),
              );
            },
          ),
        ],
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _salasFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: \\${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No conversations found.'));
          }
          final salas = snapshot.data!;
          return FutureBuilder<Map<String, String>>(
            future: _userIdToUsernameFuture,
            builder: (context, userMapSnapshot) {
              if (userMapSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              } else if (userMapSnapshot.hasError) {
                return Center(child: Text('Error: \\${userMapSnapshot.error}'));
              } else if (!userMapSnapshot.hasData) {
                return const Center(child: Text('No user data.'));
              }
              final userIdToUsername = userMapSnapshot.data!;
              return ListView.builder(
                itemCount: salas.length,
                itemBuilder: (context, index) {
                  final sala = salas[index];
                  final users = List<String>.from(sala['usuarios'] ?? []);
                  final peerId = users.firstWhere((id) => id != widget.currentUser.id, orElse: () => '');
                  final peerUsername = userIdToUsername[peerId] ?? peerId;
                  return ListTile(
                    leading: const Icon(Icons.chat),
                    title: Text(peerUsername),
                    subtitle: Text('Sala ID: \\${sala['id']}'),
                    onTap: () => _openChat(sala['id'], peerUsername),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
