import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers/auth_provider.dart';
import '../providers/favorite_provider.dart';
import '../providers/notes_provider.dart';
import '../providers/theme_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String? _imagePath;
  String? _loadedImageFor;

  Future<void> _loadImage(String username) async {
    final preferences = await SharedPreferences.getInstance();
    if (mounted && _loadedImageFor == username) {
      setState(
        () => _imagePath = preferences.getString('profile_image_$username'),
      );
    }
  }

  Future<void> _pickImage(String username) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari galeri'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Ambil foto'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    final image = await ImagePicker().pickImage(
      source: source,
      maxWidth: 720,
      maxHeight: 720,
      imageQuality: 80,
    );
    if (image == null) return;
    final preferences = await SharedPreferences.getInstance();
    final imagePath = kIsWeb
        ? 'base64:${base64Encode(await image.readAsBytes())}'
        : image.path;
    await preferences.setString('profile_image_$username', imagePath);
    if (mounted) setState(() => _imagePath = imagePath);
  }

  Future<void> _changeName(String name) async {
    final controller = TextEditingController(text: name);
    final newName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ubah nama'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nama lengkap'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (!mounted) return;
    if (newName != null && newName.isNotEmpty) {
      await context.read<AuthProvider>().updateName(newName);
    }
  }

  Future<void> _signOut() async {
    context.read<FavoriteProvider>().clearAll();
    context.read<NotesProvider>().clearAll();
    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);
    await auth.signOut();
    if (mounted) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Anda telah keluar.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Consumer<AuthProvider>(
    builder: (context, auth, child) {
      final username = auth.currentUsername;
      if (username == null) {
        _imagePath = null;
        _loadedImageFor = null;
        return Scaffold(
          appBar: AppBar(title: const Text('Profil')),
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Masuk untuk melihat profil Anda.'),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => Navigator.pushNamed(context, '/signin'),
                  child: const Text('Masuk'),
                ),
              ],
            ),
          ),
        );
      }
      if (_loadedImageFor != username) {
        _loadedImageFor = username;
        _loadImage(username);
      }
      final favorites = context.watch<FavoriteProvider>();
      final notes = context.watch<NotesProvider>();
      final theme = context.watch<ThemeProvider>();
      return Scaffold(
        appBar: AppBar(title: const Text('Profil')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 48,
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .secondaryContainer,
                    backgroundImage: _imagePath == null
                        ? null
                        : _imagePath!.startsWith('base64:')
                        ? MemoryImage(base64Decode(_imagePath!.substring(7)))
                        : (kIsWeb
                              ? NetworkImage(_imagePath!)
                              : FileImage(File(_imagePath!)) as ImageProvider),
                    child: _imagePath == null
                        ? const Icon(Icons.person, size: 48)
                        : null,
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: IconButton.filled(
                      tooltip: 'Ubah foto profil',
                      onPressed: () => _pickImage(username),
                      icon: const Icon(Icons.camera_alt_outlined),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                auth.fullname ?? username,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            Center(child: Text('@$username')),
            const SizedBox(height: 20),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.favorite_outline),
                    title: const Text('Desa favorit'),
                    trailing: Text('${favorites.count}'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.sticky_note_2_outlined),
                    title: const Text('Catatan'),
                    trailing: Text('${notes.count}'),
                  ),
                ],
              ),
            ),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.edit_outlined),
                    title: const Text('Ubah nama'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _changeName(auth.fullname ?? ''),
                  ),
                  SwitchListTile(
                    secondary: const Icon(Icons.dark_mode_outlined),
                    title: const Text('Mode gelap'),
                    value: theme.mode == ThemeMode.dark,
                    onChanged: (_) => theme.toggle(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _signOut,
              icon: const Icon(Icons.logout),
              label: const Text('Keluar'),
            ),
          ],
        ),
      );
    },
  );
}
