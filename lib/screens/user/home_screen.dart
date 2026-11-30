import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../data/api.dart';
import '../../models/models.dart';
import '../../providers/tour_cart.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/poll_builder.dart';
import 'destination_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _q = '';
  String _cat = 'Semua';

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<TourCart>();
    final name = Session.instance.name;

    return SafeArea(
      child: PollBuilder<List<Map<String, dynamic>>>(
        fetch: Api.instance.destinations,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('Gagal memuat: ${snap.error}'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final all = snap.data!.map(Destination.fromMap).toList()
            ..sort((a, b) => a.name.compareTo(b.name));
          final catSet = all.map((d) => d.category).where((c) => c.isNotEmpty).toSet();
          final cats = ['Semua', ...catSet];
          final list = all.where((d) {
            final okCat = _cat == 'Semua' || d.category == _cat;
            final okQ =
                d.name.toLowerCase().contains(_q.trim().toLowerCase());
            return okCat && okQ;
          }).toList();

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(name.isEmpty ? 'Halo!' : 'Halo, $name',
                  style: const TextStyle(color: kMuted)),
              const Text('Mau ke mana di Batam?',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              TextField(
                decoration: const InputDecoration(
                  hintText: 'Cari destinasi',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (v) => setState(() => _q = v),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: cats
                      .map((c) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(c),
                              selected: _cat == c,
                              onSelected: (_) => setState(() => _cat = c),
                            ),
                          ))
                      .toList(),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Destinasi populer',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              if (all.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                      'Belum ada destinasi. Admin dapat menambahkannya dari panel admin.',
                      textAlign: TextAlign.center),
                ),
              ...list.map((d) {
                final added = cart.contains(d.id);
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  color: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) =>
                            DestinationDetailScreen(destinationId: d.id))),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        children: [
                          CoverImage(d.cover, width: 68, height: 68),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(d.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                                Text('${d.category} · ${rupiah(d.price)}',
                                    style: const TextStyle(
                                        fontSize: 12, color: kMuted)),
                              ],
                            ),
                          ),
                          added
                              ? OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(72, 44)),
                                  onPressed: () => cart.toggle(d),
                                  child: const Text('Dipilih'))
                              : FilledButton(
                                  style: FilledButton.styleFrom(
                                      minimumSize: const Size(72, 44)),
                                  onPressed: () => cart.toggle(d),
                                  child: const Text('Tambah')),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
