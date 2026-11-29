import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';

import '../../data/models/models.dart';
import 'miro_avatar.dart';

/// Avatar anak: foto jika ada, selain itu pinguin bayi di atas warna
/// pilihan (16). Satu tempat agar semua layar sama.
class KidAvatar extends StatelessWidget {
  const KidAvatar({
    super.key,
    required this.child,
    this.size = 44,
    this.ring,
    this.border = false,
  });

  final ChildProfile child;
  final double size;
  final Color? ring;
  final bool border;

  @override
  Widget build(BuildContext context) {
    final url = child.avatarUrl;
    return MiroAvatar(
      size: size,
      background: kAvatarColors[child.colorIndex % kAvatarColors.length],
      image: url == null || url.isEmpty ? null : CachedNetworkImageProvider(url),
      ring: ring,
      border: border,
    );
  }
}
