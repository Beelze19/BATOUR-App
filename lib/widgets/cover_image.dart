import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/app_colors.dart';

/// Gambar dari URL dengan placeholder bila belum ada foto.
class CoverImage extends StatelessWidget {
  const CoverImage(this.url,
      {super.key, this.width, this.height, this.radius = 12});
  final String? url;
  final double? width;
  final double? height;
  final double radius;

  Widget _box(BuildContext context, IconData icon) => Container(
        width: width,
        height: height,
        color: context.c.placeholder,
        child: Icon(icon, color: context.c.muted),
      );

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: url == null
          ? _box(context, Icons.image_outlined)
          : CachedNetworkImage(
              imageUrl: url!,
              width: width,
              height: height,
              fit: BoxFit.cover,
              placeholder: (_, __) => _box(context, Icons.image_outlined),
              errorWidget: (_, __, ___) => _box(context, Icons.broken_image_outlined),
            ),
    );
  }
}
