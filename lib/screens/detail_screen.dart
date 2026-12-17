import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/desa_wisata.dart';
import '../models/user_note.dart';
import '../providers/auth_provider.dart';
import '../providers/favorite_provider.dart';
import '../providers/notes_provider.dart';
import '../providers/recent_provider.dart';
import '../widgets/info_section.dart';
import '../widgets/village_image.dart';

class DetailScreen extends StatefulWidget {
  const DetailScreen({required this.desa, super.key});

  final DesaWisata desa;

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  Future<void> _toggleFavorite() async {
    final auth = context.read<AuthProvider>();
    final favorites = context.read<FavoriteProvider>();
    if (!auth.isSignedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masuk untuk menyimpan desa favorit.')),
      );
      await Navigator.pushNamed(context, '/signin');
      if (!mounted || !auth.isSignedIn) return;
      await favorites.load(auth.currentUsername!);
    }
    await favorites.toggle(widget.desa.id);
  }

  Future<void> _editNote(UserNote? note) async {
    final auth = context.read<AuthProvider>();
    final notes = context.read<NotesProvider>();
    if (!auth.isSignedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masuk untuk menyimpan catatan.')),
      );
      await Navigator.pushNamed(context, '/signin');
      if (!mounted || !auth.isSignedIn) return;
      await notes.load(auth.currentUsername!);
    }
    if (!mounted) return;
    final controller = TextEditingController(text: note?.text ?? '');
    final text = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              note == null ? 'Tambah catatan' : 'Ubah catatan',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              minLines: 4,
              maxLines: 8,
              maxLength: 1000,
              decoration: const InputDecoration(
                hintText: 'Tulis rencana kunjungan, budget, atau hal yang ingin dicoba',
                border: OutlineInputBorder(),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (text != null && text.isNotEmpty && mounted) {
      await notes.saveNote(widget.desa.id, text);
    }
  }

  Future<void> _deleteNote() async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus catatan?'),
        content: const Text('Catatan desa ini akan dihapus dari perangkat.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (shouldDelete == true && mounted) {
      await context.read<NotesProvider>().deleteNote(widget.desa.id);
    }
  }

  Future<void> _openMap() async {
    final desa = widget.desa;
    if (desa.latitude == null || desa.longitude == null) return;
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': '${desa.latitude},${desa.longitude}',
    });
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Peta tidak dapat dibuka di perangkat ini.'),
        ),
      );
    }
  }

  void _showImage(BuildContext context, Widget image) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(12),
        child: InteractiveViewer(minScale: 0.8, maxScale: 4, child: image),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RecentProvider>().add(widget.desa.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final desa = widget.desa;
    final isFavorite = context.watch<FavoriteProvider>().isFavorite(desa.id);
    final note = context.watch<NotesProvider>().getNote(desa.id);
    final gallery = <String>[desa.imageAsset, ...desa.imageUrls];
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            title: Text(desa.name),
            actions: [
              IconButton(
                tooltip: 'Bagikan',
                onPressed: () => SharePlus.instance.share(
                  ShareParams(
                    text:
                        '${desa.name} — ${desa.location}\n${desa.description}',
                  ),
                ),
                icon: const Icon(Icons.share_outlined),
              ),
              if (desa.latitude != null && desa.longitude != null)
                IconButton(
                  tooltip: 'Buka di peta',
                  onPressed: _openMap,
                  icon: const Icon(Icons.map_outlined),
                ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Hero(
                tag: 'desa-${desa.id}',
                child: VillageImage(asset: desa.imageAsset),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            desa.name,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(desa.location),
                          if (desa.imageCaption != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              desa.imageCaption!,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            children: desa.attractionTypes
                                .map((type) => Chip(label: Text(type)))
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: isFavorite ? 'Hapus favorit' : 'Tambah favorit',
                      onPressed: _toggleFavorite,
                      icon: Icon(
                        isFavorite ? Icons.favorite : Icons.favorite_border,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(desa.description),
                const SizedBox(height: 16),
                _FactCard(
                  title: 'Waktu terbaik berkunjung',
                  text: desa.bestTime,
                  icon: Icons.schedule,
                ),
                _FactCard(
                  title: 'Cara menuju lokasi',
                  text: desa.howToReach,
                  icon: Icons.directions,
                ),
                InfoSection(
                  title: 'Atraksi wisata',
                  items: desa.attractions,
                  icon: Icons.landscape_outlined,
                ),
                InfoSection(
                  title: 'Budaya dan tradisi',
                  items: desa.cultures,
                  icon: Icons.museum_outlined,
                ),
                InfoSection(
                  title: 'Aktivitas',
                  items: desa.activities,
                  icon: Icons.directions_walk,
                ),
                InfoSection(
                  title: 'Fasilitas',
                  items: desa.facilities,
                  icon: Icons.room_service_outlined,
                ),
                Text('Galeri', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                SizedBox(
                  height: 150,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: gallery.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final path = gallery[index];
                      final image = path.startsWith('http')
                          ? Image.network(
                              path,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  const _GalleryPlaceholder(),
                            )
                          : VillageImage(asset: path);
                      return GestureDetector(
                        onTap: () => _showImage(context, image),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(width: 220, child: image),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Catatan saya',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        if (note == null)
                          const Text(
                            'Simpan rencana atau hal yang ingin dicoba di desa ini.',
                          )
                        else ...[
                          Text(note.text),
                          const SizedBox(height: 6),
                          Text(
                            'Terakhir diubah: ${_formatDate(note.updatedAt)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          children: [
                            FilledButton.icon(
                              onPressed: () => _editNote(note),
                              icon: Icon(
                                note == null ? Icons.add : Icons.edit_outlined,
                              ),
                              label: Text(
                                note == null
                                    ? 'Tambah catatan'
                                    : 'Ubah catatan',
                              ),
                            ),
                            if (note != null)
                              OutlinedButton.icon(
                                onPressed: _deleteNote,
                                icon: const Icon(Icons.delete_outline),
                                label: const Text('Hapus'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}

class _FactCard extends StatelessWidget {
  const _FactCard({
    required this.title,
    required this.text,
    required this.icon,
  });
  final String title;
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    child: ListTile(
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(title),
      subtitle: Text(text),
    ),
  );
}

class _GalleryPlaceholder extends StatelessWidget {
  const _GalleryPlaceholder();

  @override
  Widget build(BuildContext context) => Container(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    alignment: Alignment.center,
    child: const Icon(Icons.image_not_supported_outlined, size: 40),
  );
}
