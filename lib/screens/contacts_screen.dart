import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/chat_bloc.dart';
import '../models/user.dart';
import '../services/sala_service.dart';
import 'chat_screen.dart';

class ContactsScreen extends StatefulWidget {
  final User currentUser;
  const ContactsScreen({Key? key, required this.currentUser}) : super(key: key);

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  late Future<List<UserContact>> _contactsFuture;

  @override
  void initState() {
    super.initState();
    _contactsFuture = fetchContacts();
  }

  Future<List<UserContact>> fetchContacts() async {
    final response = await http.get(
      Uri.parse('http://192.168.1.21:3001/v1/usuarios/search?criteria=%7B%7D'),
      headers: {'accept': 'application/json'},
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final items = data['items'] as List<dynamic>;
      return items.map((item) => UserContact.fromJson(item)).toList();
    } else {
      throw Exception('Failed to load contacts');
    }
  }

  Future<void> _handleContactTap(UserContact contact) async {
    final currentUser = widget.currentUser;
    final userIds = [currentUser.id, contact.id]..sort();
    try {
      // Try to find an existing sala
      final sala = await SalaService.findSalaWithUsers(userIds);
      String salaId;
      if (sala != null) {
        salaId = sala['id'];
      } else {
        // Create new sala
        final newSala = await SalaService.createSala(
          usuAudit: currentUser.id,
          usuarios: userIds,
        );
        salaId = newSala['id'];
      }
      // Navigate to chat screen
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => BlocProvider(
            create: (_) => ChatBloc(serverUrl: ''), // Pass correct serverUrl if needed
            child: ChatScreen(
              currentUserId: currentUser.username,
              peerId: contact.username,
              serverUrl: '', // Pass correct serverUrl if needed
              salaId: salaId,
            ),
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: \\${e.toString()}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Contacts')),
      body: FutureBuilder<List<UserContact>>(
        future: _contactsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: \\${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No contacts found.'));
          }
          final contacts = snapshot.data!;
          return ListView.builder(
            itemCount: contacts.length,
            itemBuilder: (context, index) {
              final contact = contacts[index];
              if (contact.id == widget.currentUser.id) return Container(); // Don't show self
              return ListTile(
                leading: const Icon(Icons.person),
                title: Text(contact.username),
                subtitle: Text(contact.email),
                onTap: () => _handleContactTap(contact),
              );
            },
          );
        },
      ),
    );
  }
}

class UserContact {
  final String id;
  final String username;
  final String email;

  UserContact({required this.id, required this.username, required this.email});

  factory UserContact.fromJson(Map<String, dynamic> json) {
    return UserContact(
      id: json['id'] ?? '',
      username: json['username'] ?? '',
      email: json['email'] ?? '',
    );
  }
}
