import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/user.dart';

class LoginScreen extends StatefulWidget {
  final void Function(User) onLogin;
  const LoginScreen({super.key, required this.onLogin});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final username = _usernameController.text.trim();
    final password = _passwordController.text;
    try {
      final criteria = json.encode({
        "filter": {
          "property": "username",
          "rule": "eq",
          "value": username
        }
      });
      final url = Uri.parse('http://192.168.1.21:3001/v1/usuarios/search?criteria=' + Uri.encodeComponent(criteria));
      final response = await http.get(url, headers: {'accept': 'application/json'});
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List users = data is Map && data['items'] != null ? data['items'] : [];
        if (users.isEmpty) {
          setState(() {
            _error = 'Usuario no encontrado';
            _loading = false;
          });
          return;
        }
        final userData = users[0];
        if (userData['password'] == password) {
          widget.onLogin(User.fromJson(userData));
        } else {
          setState(() {
            _error = 'Contraseña incorrecta';
            _loading = false;
          });
          return;
        }
      } else {
        setState(() {
          _error = 'Error de servidor';
          _loading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Error de red';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextFormField(
                controller: _usernameController,
                decoration: const InputDecoration(labelText: 'Nombre de usuario'),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Ingrese un nombre de usuario' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordController,
                decoration: const InputDecoration(labelText: 'Contraseña'),
                obscureText: true,
                validator: (value) =>
                    value == null || value.isEmpty ? 'Ingrese la contraseña' : null,
              ),
              const SizedBox(height: 24),
              if (_error != null)
                Text(_error!, style: const TextStyle(color: Colors.red)),
              if (_loading)
                const CircularProgressIndicator()
              else
                ElevatedButton(
                  onPressed: _submit,
                  child: const Text('Entrar'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
