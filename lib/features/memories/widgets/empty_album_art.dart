import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/miro_tokens.dart';
import '../../../shared/widgets/dashed.dart';
import '../../../shared/widgets/mascot/mascot.dart';

/// Ilustrasi album kosong (desain 49): tiga bingkai foto bergaris putus,
/// miring, dengan ikon kamera, dan Mink di depan kanan.
class EmptyAlbumArt extends StatelessWidget {
  const EmptyAlbumArt({super.key});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: 240,
        height: 170,
        child: Stack(
          children: [
            _frame(left: 20, top: 30, angle: -0.08, color: MiroColors.sky50),
            _frame(left: 120, top: 10, angle: 0.07, color: MiroColors.coral100),
            _frame(left: 62, top: 54, angle: -0.03, color: MiroColors.green100),
            const Positioned(
              right: 0,
              bottom: 0,
              child: MascotImage(pose: MascotPose.main, height: 128, width: 96),
            ),
          ],
        ),
      ),
    );
  }

  Widget _frame({
    required double left,
    required double top,
    required double angle,
    required Color color,
  }) =>
      Positioned(
        left: left,
        top: top,
        child: Transform.rotate(
          angle: angle,
          child: Container(
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(MiroRadius.md),
            ),
            child: DashedBorder(
              color: MiroColors.navy300,
              radius: MiroRadius.md,
              child: Center(
                child: Icon(
                  PhosphorIcons.camera(PhosphorIconsStyle.bold),
                  color: MiroColors.navy400,
                  size: 28,
                ),
              ),
            ),
          ),
        ),
      );
}
