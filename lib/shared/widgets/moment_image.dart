import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/theme/miro_tokens.dart';

/// Foto momen: URL jaringan (publik atau signed), atau `asset:` untuk data
/// contoh. Gagal muat = kotak abu, tidak pernah crash (QA §4).
class MomentImage extends StatelessWidget {
  const MomentImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.cacheWidth = 600,
  });

  final String url;
  final BoxFit fit;

  /// Lebar decode (PERFORMANCE: jangan decode foto penuh di grid).
  final int cacheWidth;

  @override
  Widget build(BuildContext context) {
    const fallback = ColoredBox(color: MiroColors.navy100);
    if (url.startsWith('asset:')) {
      return Image.asset(
        url.substring(6),
        fit: fit,
        cacheWidth: cacheWidth,
        errorBuilder: (_, __, ___) => fallback,
      );
    }
    return CachedNetworkImage(
      imageUrl: url,
      fit: fit,
      memCacheWidth: cacheWidth,
      fadeInDuration: MiroMotion.fast,
      placeholder: (_, __) => fallback,
      errorWidget: (_, __, ___) => fallback,
    );
  }
}
