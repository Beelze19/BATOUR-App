import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/ui.dart';
import '../../data/api.dart';
import '../../models/models.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/poll_builder.dart';
import 'homestay_form_screen.dart';
import 'photo_manager_screen.dart';
import '../../core/app_colors.dart';

class AdminHomestaysScreen extends StatelessWidget {
  const AdminHomestaysScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: PollBuilder<List<Map<String, dynamic>>>(
        fetch: Api.instance.branches,
        builder: (context, bs) {
          return PollBuilder<List<Map<String, dynamic>>>(
            fetch: Api.instance.homestays,
            builder: (context, hs) {
              if (bs.hasError || hs.hasError) {
                return Center(child: Text('Gagal memuat: ${bs.error ?? hs.error}'));
              }
              if (!bs.hasData || !hs.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final branches = bs.data!.map(Branch.fromMap).toList()
                ..sort((a, b) => a.name.compareTo(b.name));
              final rooms = hs.data!.map(Homestay.fromMap).toList()
                ..sort((a, b) => a.name.compareTo(b.name));

              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text('Homestay',
                      style: TextStyle(
                          fontSize: 24, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: branches.isEmpty
                        ? () => showMsg(context,
                            'Belum ada cabang. Isi data contoh di Dashboard dulu.')
                        : () => Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => const HomestayFormScreen())),
                    child: const Text('Tambah kamar baru'),
                  ),
                  const SizedBox(height: 12),
                  for (final b in branches) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(b.name,
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w700)),
                          ),
                          TextButton(
                            onPressed: () async {
                              final n = await askText(context,
                                  'Ubah nama cabang', 'Nama cabang',
                                  initial: b.name);
                              if (n == null || n.isEmpty || !context.mounted) {
                                return;
                              }
                              final a = await askText(context,
                                  'Alamat cabang', 'Alamat',
                                  initial: b.address);
                              if (a == null || !context.mounted) return;
                              await runSafe(
                                  context,
                                  () => Api.instance.updateBranch(b.id, n, a),
                                  success: 'Cabang diperbarui');
                            },
                            child: const Text('Ubah cabang'),
                          ),
                        ],
                      ),
                    ),
                    ...rooms.where((r) => r.branchId == b.id).map((r) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Panel(
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    CoverImage(r.cover, width: 60, height: 60),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(r.name,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w700)),
                                          Text(
                                              '${rupiah(r.price)} / malam · maks. ${r.capacity} tamu',
                                              style: TextStyle(
                                                  fontSize: 12, color: context.c.muted)),
                                          Text(r.facilities.join(', '),
                                              style: TextStyle(
                                                  fontSize: 12, color: context.c.muted)),
                                        ],
                                      ),
                                    ),
                                    Switch(
                                      value: r.active,
                                      onChanged: (v) => runSafe(
                                          context,
                                          () => Api.instance
                                              .update('homestays', r.id, {'active': v})),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => Navigator.of(context)
                                            .push(MaterialPageRoute(
                                                builder: (_) =>
                                                    HomestayFormScreen(
                                                        homestay: r))),
                                        child: const Text('Ubah data'),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => Navigator.of(context)
                                            .push(MaterialPageRoute(
                                                builder: (_) =>
                                                    PhotoManagerScreen(
                                                      collection: 'homestays',
                                                      docId: r.id,
                                                      title:
                                                          '${b.name} · ${r.name}',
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
                ],
              );
            },
          );
        },
      ),
    );
  }
}
