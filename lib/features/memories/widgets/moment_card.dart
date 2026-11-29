import 'package:flutter/material.dart';

import '../../../core/l10n/tr.dart';
import '../../../core/theme/miro_tokens.dart';
import '../../../data/models/models.dart';
import '../../../data/repositories/phase5_repositories.dart';
import '../../../shared/widgets/kid_avatar.dart';
import '../../../shared/widgets/miro_avatar.dart';
import '../../../shared/widgets/miro_chip.dart';
import '../../../shared/widgets/miro_pressable.dart';
import '../../../shared/widgets/moment_image.dart';
import '../../adventure/labels.dart';

/// Kartu momen polaroid di grid Memori (HANDOFF 9).
class MomentCard extends StatelessWidget {
  const MomentCard({
    super.key,
    required this.moment,
    required this.title,
    required this.kids,
    required this.photoHeight,
    required this.onTap,
  });

  final Moment moment;
  final String title;
  final List<ChildProfile> kids;
  final double photoHeight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final role = roleColor(moment.roleId);
    final roleName = context.roleShort(
      RoleData(id: moment.roleId, nameId: moment.roleId, nameEn: moment.roleId),
    );
    final date = context.shortDate(moment.completedAt);
    return MiroPressable(
      onTap: onTap,
      color: MiroColors.white,
      lipColor: MiroColors.navy200,
      lip: MiroLip.card,
      radius: MiroRadius.lg,
      border: Border.all(color: MiroColors.navy100, width: 2),
      padding: const EdgeInsets.all(MiroSpace.x2),
      semanticsLabel: context.tr(
        'memories.cardLabel',
        args: {'title': title, 'role': roleName, 'date': date},
      ),
      excludeChildSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: photoHeight,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(MiroRadius.md),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(
                    color: role.soft,
                    child: MomentImage(
                      url: moment.photoUrls.first,
                      cacheWidth: 400,
                    ),
                  ),
                  Positioned(
                    left: 8,
                    top: 8,
                    child: MiroPill(label: roleName, role: role),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: MiroText.bodyStrong
                      .copyWith(fontSize: 15, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        date,
                        style: MiroText.label.copyWith(color: MiroColors.ink2),
                      ),
                    ),
                    AvatarStack(
                      size: 22,
                      avatars: [
                        for (final k in kids)
                          if (moment.childIds.contains(k.id))
                            KidAvatar(child: k, size: 22, border: true),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
