import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/ui.dart';
import '../../data/api.dart';
import '../../models/models.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/poll_builder.dart';
import 'destination_form_screen.dart';
import 'photo_manager_screen.dart';
import '../../core/app_colors.dart';

class AdminDestinationsScreen extends StatefulWidget {
  const AdminDestinationsScreen({super.key});

  @override
  State<AdminDestinationsScreen> createState() =>
      _AdminDestinationsScreenState();
}

class _AdminDestinationsScreenState extends State<AdminDestinationsScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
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
          final list = snap.data!.map(Destination.fromMap).where((d) {
            return d.name.toLowerCase().contains(_q.trim().toLowerCase());
          }).toList()
            ..sort((a, b) => a.name.compareTo(b.name));

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text('Destinasi',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              TextField(
                decoration: const InputDecoration(
                    hintText: 'Cari destinasi', prefixIcon: Icon(Icons.search)),
                onChanged: (v) => setState(() => _q = v),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const DestinationFormScreen())),
                child: const Text('Tambah destinasi baru'),
              ),
              const SizedBox(height: 12),
              if (list.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Belum ada destinasi.',
                      textAlign: TextAlign.center),
                ),
              ...list.map((d) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Panel(
                      child: Column(
                        children: [
                          Row(
                            children: [
                              CoverImage(d.cover, width: 60, height: 60),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(d.name,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700)),
                                    Text(
                                        '${d.category} · ${rupiah(d.price)} · ${d.photos.length} foto',
                                        style: TextStyle(
                                            fontSize: 12, color: context.c.muted)),
                                  ],
                                ),
                              ),
                              Switch(
                                value: d.active,
                                onChanged: (v) => runSafe(
                                    context,
                                    () => Api.instance
                                        .update('destinations', d.id, {'active': v})),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                          builder: (_) => DestinationFormScreen(
                                              destination: d))),
                                  child: const Text('Ubah data'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                          builder: (_) => PhotoManagerScreen(
                                                collection: 'destinations',
                                                docId: d.id,
                                                title: d.name,
                                              ))),
                                  child: const Text('Kelola foto'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )),
            ],
          );
        },
      ),
    );
  }
}
