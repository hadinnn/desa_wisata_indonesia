import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/favorite_provider.dart';
import '../providers/notes_provider.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    if (_name.text.trim().isEmpty || _username.text.trim().isEmpty) {
      setState(() => _error = 'Nama dan nama pengguna wajib diisi.');
      return;
    }
    if (_password.text.length < 8) {
      setState(() => _error = 'Kata sandi minimal 8 karakter.');
      return;
    }
    setState(() {
      _error = null;
      _busy = true;
    });
    final auth = context.read<AuthProvider>();
    final favorites = context.read<FavoriteProvider>();
    final notes = context.read<NotesProvider>();
    final success = await auth.signUp(
      _name.text,
      _username.text,
      _password.text,
    );
    if (!mounted) return;
    if (!success) {
      setState(() {
        _busy = false;
        _error = 'Nama pengguna sudah terdaftar';
      });
      return;
    }
    final username = auth.currentUsername!;
    await favorites.load(username);
    await notes.load(username);
    if (!mounted) return;
    Navigator.popUntil(
      context,
      (route) =>
          route.settings.name != '/signin' && route.settings.name != '/signup',
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Buat akun')),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nama lengkap'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _username,
                autocorrect: false,
                decoration: const InputDecoration(labelText: 'Nama pengguna'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _password,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Kata sandi (minimal 8 karakter)',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _busy ? null : _signUp,
                child: Text(_busy ? 'Memproses…' : 'Daftar'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
