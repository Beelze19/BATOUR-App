import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../data/api.dart';
import '../models/models.dart';
import 'poll_builder.dart';
import '../core/app_colors.dart';

/// Galeri foto untuk halaman user. Mengambil data dari server secara berkala, sehingga
/// foto yang ditambah/diganti/dihapus admin ikut berubah.
class PhotoGallery extends StatefulWidget {
  const PhotoGallery({
    super.key,
    required this.collection, // 'destinations' / 'homestays'
    required this.docId,
    this.height = 260,
  });

  final String collection;
  final String docId;
  final double height;

  @override
  State<PhotoGallery> createState() => _PhotoGalleryState();
}

class _PhotoGalleryState extends State<PhotoGallery> {
  final _page = PageController();
  int _index = 0;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PollBuilder<Map<String, dynamic>>(
      fetch: () => Api.instance.item(widget.collection, widget.docId),
      builder: (context, snap) {
        final photos = photoUrls(snap.data);
        if (photos.isEmpty) {
          return Container(
            height: widget.height,
            color: context.c.placeholder,
            alignment: Alignment.center,
            child: const Text('Belum ada foto'),
          );
        }
        final current = _index.clamp(0, photos.length - 1);
        return SizedBox(
          height: widget.height,
          child: Stack(
            children: [
              PageView.builder(
                controller: _page,
                itemCount: photos.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) => CachedNetworkImage(
                  imageUrl: photos[i],
                  fit: BoxFit.cover,
                  width: double.infinity,
                  placeholder: (_, __) =>
                      const Center(child: CircularProgressIndicator()),
                  errorWidget: (_, __, ___) =>
                      const Center(child: Icon(Icons.broken_image)),
                ),
              ),
              Positioned(
                right: 12,
                bottom: 12,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text('${current + 1}/${photos.length}',
                      style: const TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
