import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/desa_data.dart';
import '../models/desa_wisata.dart';
import '../providers/recent_provider.dart';
import '../widgets/item_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _openDetail(BuildContext context, DesaWisata desa) {
    Navigator.pushNamed(context, '/detail', arguments: desa);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Desa Wisata Indonesia'),
      leading: Padding(
        padding: const EdgeInsets.all(8),
        child: Image.asset('images/logo_desa_wisata.png'),
      ),
      centerTitle: false,
    ),
    body: desaList.isEmpty
        ? const Center(child: Text('Belum ada data desa wisata.'))
        : Consumer<RecentProvider>(
            builder: (context, recent, child) {
              final visited = recent.recentIds
                  .map(
                    (id) => desaList.where((desa) => desa.id == id).firstOrNull,
                  )
                  .whereType<DesaWisata>()
                  .toList();
              return CustomScrollView(
                slivers: [
                  if (visited.isNotEmpty) ...[
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                        child: Text(
                          'Baru dilihat',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 48,
                        child: ListView(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          scrollDirection: Axis.horizontal,
                          children: visited
                              .map(
                                (desa) => Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  child: ActionChip(
                                    avatar: const Icon(Icons.history, size: 18),
                                    label: Text(desa.name),
                                    onPressed: () => _openDetail(context, desa),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                  ],
                  SliverPadding(
                    padding: const EdgeInsets.all(12),
                    sliver: SliverGrid.builder(
                      itemCount: desaList.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 0.76,
                          ),
                      itemBuilder: (context, index) {
                        final desa = desaList[index];
                        return ItemCard(
                          desa: desa,
                          onTap: () => _openDetail(context, desa),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
  );
}
