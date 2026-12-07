import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/app_theme.dart';
import '../../core/ui.dart';
import '../../data/api.dart';
import '../../models/models.dart';
import '../../services/photo_service.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/poll_builder.dart';
import '../../core/app_colors.dart';

/// Admin menambah, menghapus, dan memilih sampul foto.
/// Perubahan terlihat di halaman user dalam beberapa detik.
class PhotoManagerScreen extends StatefulWidget {
  const PhotoManagerScreen({
    super.key,
    required this.collection, // 'destinations' / 'homestays'
    required this.docId,
    required this.title,
  });

  final String collection;
  final String docId;
  final String title;

  @override
  State<PhotoManagerScreen> createState() => _PhotoManagerScreenState();
}

class _PhotoManagerScreenState extends State<PhotoManagerScreen> {
  final _service = PhotoService();
  bool _busy = false;

  Future<void> _add() async {
    final picked =
        await ImagePicker().pickMultiImage(imageQuality: 80, maxWidth: 1600);
    if (picked.isEmpty || !mounted) return;
    setState(() => _busy = true);
    await runSafe(
      context,
      () => _service.addPhotos(widget.collection, widget.docId,
          picked),
      success: '${picked.length} foto ditambahkan',
    );
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Foto · ${widget.title}')),
      body: PollBuilder<Map<String, dynamic>>(
        fetch: () => Api.instance.item(widget.collection, widget.docId),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('Gagal memuat: ${snap.error}'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final photos = rawPhotos(snap.data);
          return Column(
            children: [
              if (_busy) const LinearProgressIndicator(),
              Container(
                width: double.infinity,
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFCFE5E8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Perubahan langsung terlihat di halaman pengguna, tanpa perlu menyimpan lagi.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF07484F)),
                ),
              ),
              Expanded(
                child: photos.isEmpty
                    ? const Center(child: Text('Belum ada foto'))
                    : GridView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 0.82,
                        ),
                        itemCount: photos.length,
                        itemBuilder: (context, i) {
                          final p = photos[i];
                          final photoId = p['id'] as int;
                          return Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: context.c.surface,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              children: [
                                Expanded(
                                  child: Stack(
                                    children: [
                                      Positioned.fill(
                                        child: CoverImage(p['url'] as String?,
                                            radius: 10),
                                      ),
                                      if (i == 0)
                                        Positioned(
                                          left: 6,
                                          top: 6,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: context.c.ink,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: const Text('Sampul',
                                                style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 11)),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                if (i != 0)
                                  TextButton(
                                    onPressed: _busy
                                        ? null
                                        : () => runSafe(
                                            context,
                                            () => _service.setCover(photoId)),
                                    child: const Text('Jadikan sampul'),
                                  ),
                                TextButton(
                                  onPressed: _busy
                                      ? null
                                      : () async {
                                          if (!await askConfirm(
                                              context,
                                              'Hapus foto?',
                                              'Foto akan hilang dari halaman pengguna.',
                                              yes: 'Hapus')) return;
                                          if (!context.mounted) return;
                                          await runSafe(
                                              context,
                                              () => _service.removePhoto(photoId));
                                        },
                                  child: Text('Hapus',
                                      style:
                                          TextStyle(color: context.c.danger)),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: ElevatedButton(
                    onPressed: _busy ? null : _add,
                    child: const Text('Tambah foto'),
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
