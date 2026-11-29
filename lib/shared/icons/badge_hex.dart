import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/game/badges.dart';

// Lencana segi enam (DESIGN_SYSTEM §7.15, HANDOFF 22/31). Bentuk disalin
// dari mockup 31; warna tingkat adalah warna ilustrasi (pengecualian aturan
// 1 untuk folder ini).

/// Lencana segi enam dengan bingkai warna tingkat dan ikon di tengah.
class BadgeHex extends StatelessWidget {
  const BadgeHex({
    super.key,
    required this.tier,
    required this.icon,
    this.size = 80,
  });

  final BadgeTier tier;
  final IconData icon;

  /// Lebar; tinggi = lebar × 84/80.
  final double size;

  static const _hex = 'M40 4 72 22v36L40 76 8 58V22Z';
  static const _inner = 'M40 13 64 27v26L40 67 16 53V27Z';

  @override
  Widget build(BuildContext context) {
    final (face, lip, ink) = switch (tier) {
      BadgeTier.bronze => ('#C8865A', '#A86A3E', const Color(0xFF0A264F)),
      BadgeTier.silver => ('#AFC0D3', '#8496AD', const Color(0xFF0A264F)),
      BadgeTier.gold => ('#F5A524', '#D98A0E', const Color(0xFF0A264F)),
      BadgeTier.none => ('#D7E0EC', '#C2CEDD', const Color(0xFF9AAAC0)),
    };
    final svg = '<svg viewBox="0 0 80 84" xmlns="http://www.w3.org/2000/svg">'
        '<path d="$_hex" transform="translate(0 6)" fill="$lip"/>'
        '<path d="$_hex" fill="$face"/>'
        '<path d="$_inner" fill="#FFFFFF"/></svg>';
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size * 84 / 80,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SvgPicture.string(svg, width: size, height: size * 84 / 80),
            Padding(
              padding: EdgeInsets.only(bottom: size * 0.1),
              child: Icon(icon, size: size * 0.32, color: ink),
            ),
          ],
        ),
      ),
    );
  }
}
