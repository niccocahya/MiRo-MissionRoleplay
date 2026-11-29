import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/l10n/tr.dart';
import '../../../core/theme/miro_tokens.dart';
import '../../../shared/widgets/dashed.dart';
import '../../../shared/widgets/miro_pressable.dart';
import '../../../shared/widgets/motion/miro_motion.dart';

/// Foto terisi (polaroid miring) dan slot kosong putus-putus (HANDOFF 7).
class PhotoPolaroid extends StatelessWidget {
  const PhotoPolaroid({
    super.key,
    required this.bytes,
    required this.label,
    required this.tilt,
    required this.semantics,
    required this.onTap,
  });

  final Uint8List bytes;
  final String label;
  final double tilt;
  final String semantics;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MiroPopIn(
      child: Transform.rotate(
        angle: tilt,
        child: MiroPressable(
          onTap: onTap,
          color: MiroColors.white,
          lipColor: MiroColors.navy200,
          lip: MiroLip.card,
          radius: 10,
          border: Border.all(color: MiroColors.navy100, width: 2),
          semanticsLabel: semantics,
          excludeChildSemantics: true,
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
          child: Column(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image.memory(
                    bytes,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    cacheWidth: 300,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: MiroText.small.copyWith(color: MiroColors.ink2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EmptyPhotoSlot extends StatelessWidget {
  const EmptyPhotoSlot({
    super.key,
    required this.enabled,
    required this.onTap,
  });

  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MiroPressable(
      onTap: onTap,
      enabled: enabled,
      color: MiroColors.app,
      lipColor: MiroColors.app,
      lip: 0,
      radius: MiroRadius.lg,
      semanticsLabel: context.tr('capture.add'),
      excludeChildSemantics: true,
      child: DashedBorder(
        color: MiroColors.sky400,
        radius: MiroRadius.lg,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                PhosphorIcons.camera(PhosphorIconsStyle.bold),
                size: 26,
                color: MiroColors.sky700,
              ),
              const SizedBox(height: 4),
              Text(
                context.tr('capture.add'),
                style: MiroText.label.copyWith(
                  color: MiroColors.sky700,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
