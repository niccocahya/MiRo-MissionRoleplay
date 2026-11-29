import 'package:flutter/material.dart';

import '../../../core/theme/miro_tokens.dart';
import 'mascot.dart';

/// Maskot dengan balon bicara di kanannya (HANDOFF 01, 16, 23 sampai 27).
/// Balon diangkat [bubbleLift] dari bawah agar ekornya menunjuk ke kepala
/// maskot. Di layar pendek maskot otomatis mengecil (RESPONSIVE §3).
class MascotSays extends StatelessWidget {
  const MascotSays({
    super.key,
    required this.text,
    this.pose = MascotPose.main,
    this.mascotHeight = 110,
    this.mascotWidth = 78,
    this.bubbleLift = 36,
  });

  final String text;
  final MascotPose pose;
  final double mascotHeight;
  final double mascotWidth;
  final double bubbleLift;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        MascotImage(
          pose: pose,
          height: mascotHeight,
          width: mascotWidth,
          float: true,
        ),
        const SizedBox(width: MiroSpace.x2),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: bubbleLift),
            child: SpeechBubble(text: text),
          ),
        ),
      ],
    );
  }
}
