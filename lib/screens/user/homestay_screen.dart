import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../data/api.dart';
import '../../models/models.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/poll_builder.dart';
import 'homestay_booking_screen.dart';
import '../../core/app_colors.dart';

class HomestayScreen extends StatefulWidget {
  const HomestayScreen({super.key});

  @override
  State<HomestayScreen> createState() => _HomestayScreenState();
}

class _HomestayScreenState extends State<HomestayScreen> {
  String? _branchId;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: PollBuilder<List<Map<String, dynamic>>>(
        fetch: Api.instance.branches,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('Gagal memuat: ${snap.error}'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final branches = snap.data!.map(Branch.fromMap).toList()
            ..sort((a, b) => a.name.compareTo(b.name));
          if (branches.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Belum ada data homestay.',
                    textAlign: TextAlign.center),
              ),
            );
          }
          final branch = branches.firstWhere((b) => b.id == _branchId,
              orElse: () => branches.first);

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text('Homestay BATOUR',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: branches
                    .map((b) => ChoiceChip(
                          label: Text(b.name),
                          selected: b.id == branch.id,
                          onSelected: (_) => setState(() => _branchId = b.id),
                        ))
                    .toList(),
              ),
              if (branch.address.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(branch.address,
                      style: TextStyle(color: context.c.muted)),
                ),
              const SizedBox(height: 12),
              _Rooms(branch: branch),
            ],
          );
        },
      ),
    );
  }
}

class _Rooms extends StatelessWidget {
  const _Rooms({required this.branch});
  final Branch branch;

  @override
  Widget build(BuildContext context) {
    return PollBuilder<List<Map<String, dynamic>>>(
      watchKey: branch.id,
      fetch: () => Api.instance.homestays(branchId: branch.id),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()));
        }
        final rooms = snap.data!
            .map(Homestay.fromMap)
            .where((h) => h.active)
            .toList()
          ..sort((a, b) => a.name.compareTo(b.name));
        if (rooms.isEmpty) {
          return const Text('Belum ada kamar di cabang ini.');
        }
        return Column(
          children: rooms
              .map((h) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    color: context.c.surface,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => HomestayBookingScreen(
                              homestay: h, branchName: branch.name),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Row(
                          children: [
                            CoverImage(h.cover, width: 80, height: 80),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(h.name,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700)),
                                  Text(
                                      'Maks. ${h.capacity} tamu · ${h.facilities.join(', ')}',
                                      style: TextStyle(
                                          fontSize: 12, color: context.c.muted)),
                                  const SizedBox(height: 4),
                                  Text('${rupiah(h.price)} / malam',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: context.c.teal)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ))
              .toList(),
        );
      },
    );
  }
}
