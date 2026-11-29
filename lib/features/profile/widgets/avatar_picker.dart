import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/l10n/tr.dart';
import '../../../core/theme/miro_tokens.dart';
import '../../../data/models/models.dart';
import '../../../shared/widgets/kid_avatar.dart';
import '../../../shared/widgets/miro_avatar.dart';
import '../../../shared/widgets/miro_icon_button.dart';
import '../../../shared/widgets/miro_pressable.dart';

/// Avatar besar + tombol kamera + pilihan warna (HANDOFF 39).
class AvatarPicker extends StatelessWidget {
  const AvatarPicker({
    super.key,
    required this.child,
    required this.colorIndex,
    required this.onColor,
    required this.onPhoto,
    this.photo,
  });

  final ChildProfile child;
  final int colorIndex;
  final Uint8List? photo;
  final ValueChanged<int> onColor;
  final VoidCallback onPhoto;

  @override
  Widget build(BuildContext context) {
    final bg = kAvatarColors[colorIndex % kAvatarColors.length];
    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            if (photo != null)
              MiroAvatar(size: 88, background: bg, image: MemoryImage(photo!))
            else if (child.avatarUrl != null)
              KidAvatar(child: child, size: 88)
            else
              MiroAvatar(size: 88, background: bg),
            Positioned(
              right: -6,
              bottom: -4,
              child: MiroIconButton(
                icon: PhosphorIcons.camera(PhosphorIconsStyle.bold),
                label: context.tr('childEdit.photo'),
                onPressed: onPhoto,
              ),
            ),
          ],
        ),
        const SizedBox(height: MiroSpace.x4),
        Wrap(
          spacing: 10,
          children: [
            for (var i = 0; i < kAvatarColors.length; i++)
              MiroPressable(
                onTap: () => onColor(i),
                circle: true,
                color: kAvatarColors[i],
                lipColor: kAvatarColors[i],
                lip: 0,
                selected: i == colorIndex,
                semanticsLabel:
                    context.tr('childEdit.color', args: {'n': i + 1}),
                border: Border.all(
                  color:
                      i == colorIndex ? MiroRole.chef.base : MiroColors.white,
                  width: 3,
                ),
                child: const SizedBox(width: 42, height: 42),
              ),
          ],
        ),
      ],
    );
  }
}
