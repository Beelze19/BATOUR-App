import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/ui.dart';
import '../../data/api.dart';
import '../../models/models.dart';
import '../../providers/tour_cart.dart';
import '../../widgets/photo_gallery.dart';
import '../../widgets/poll_builder.dart';
import '../../core/app_colors.dart';

class DestinationDetailScreen extends StatelessWidget {
  const DestinationDetailScreen({super.key, required this.destinationId});
  final String destinationId;

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<TourCart>();
    return Scaffold(
      appBar: AppBar(title: const Text('Detail destinasi')),
      body: PollBuilder<Map<String, dynamic>>(
        fetch: () => Api.instance.item('destinations', destinationId),
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('Destinasi tidak ditemukan'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final d = Destination.fromMap(snap.data!);
          final added = cart.contains(d.id);
          return Column(
            children: [
              Expanded(
                child: ListView(
                  children: [
                    PhotoGallery(
                        collection: 'destinations', docId: destinationId),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(d.name,
                              style: const TextStyle(
                                  fontSize: 24, fontWeight: FontWeight.w800)),
                          Text(d.category,
                              style: TextStyle(color: context.c.muted)),
                          const SizedBox(height: 12),
                          Panel(
                            child: Column(children: [
                              KV('Harga tiket', rupiah(d.price)),
                              KV('Jam buka',
                                  d.openHours.isEmpty ? '-' : d.openHours),
                            ]),
                          ),
                          const SizedBox(height: 12),
                          Text(d.description.isEmpty
                              ? 'Belum ada deskripsi.'
                              : d.description),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: ElevatedButton(
                    onPressed: () => cart.toggle(d),
                    child: Text(added ? 'Hapus dari tour' : 'Tambah ke tour'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
