import 'package:flutter/material.dart';

import '../../../core/game/badges.dart';
import '../../../core/l10n/tr.dart';
import '../../../core/theme/miro_tokens.dart';
import '../../../data/models/models.dart';
import '../../../shared/icons/badge_hex.dart';
import '../../../shared/widgets/mascot/mascot.dart';
import '../../../shared/widgets/miro_card.dart';
import '../../../shared/widgets/miro_progress.dart';
import '../../adventure/labels.dart';
import '../../celebrate/new_badge_page.dart';
import '../badge_providers.dart';

/// Kartu "Sertifikat berikutnya" dan tile lencana (HANDOFF 22).
class NextCertificate extends StatelessWidget {
  const NextCertificate({
    super.key,
    required this.roleId,
    required this.a,
  });

  final String roleId;
  final ChildAchievements a;

  @override
  Widget build(BuildContext context) {
    final done = a.donePerRole[roleId] ?? 0;
    final total = a.totalPerRole[roleId] ?? 0;
    return MiroCard(
      variant: MiroCardVariant.navy,
      radius: MiroRadius.xxl,
      lip: MiroLip.hero,
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('badges.nextCert'),
                    style: MiroText.label.copyWith(
                      color: MiroColors.amber500,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.tr(
                      'badges.certTitle',
                      args: {'role': context.roleFull(roleId)},
                    ),
                    style: MiroText.h2.copyWith(color: MiroColors.white),
                  ),
                  const SizedBox(height: 10),
                  MiroProgressBar(
                    value: total == 0 ? 0 : done / total,
                    track: MiroColors.navy700,
                    height: 10,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.tr(
                      'badges.certBody',
                      args: {
                        'done': done,
                        'total': total,
                        'role': context.roleShort(
                          RoleData(id: roleId, nameId: roleId, nameEn: roleId),
                        ),
                      },
                    ),
                    style: MiroText.label.copyWith(color: MiroColors.sky200),
                  ),
                ],
              ),
            ),
          ),
          MascotImage(
            pose: MascotPose.winFor(roleColor(roleId)),
            height: 120,
            width: 92,
          ),
        ],
      ),
    );
  }
}

class BadgeTile extends StatelessWidget {
  const BadgeTile({
    super.key,
    required this.def,
    required this.a,
  });

  final BadgeDef def;
  final ChildAchievements a;

  @override
  Widget build(BuildContext context) {
    final tier = a.tierOf(def);
    final count = a.counts[def.id] ?? 0;
    final title = context.tr('badge.${def.id}.title');
    final sub = tier == BadgeTier.none
        ? context.tr('badges.progress', args: {'n': count, 'total': def.bronze})
        : context.tr('badge.tier.${tier.name}');
    final subColor = switch (tier) {
      BadgeTier.bronze => MiroColors.amber900,
      BadgeTier.gold => MiroColors.amber800,
      _ => MiroColors.navy500,
    };
    return Semantics(
      label: '$title, $sub',
      excludeSemantics: true,
      child: Column(
        children: [
          BadgeHex(tier: tier, icon: badgeIcon(def.id), size: 64),
          const SizedBox(height: 6),
          Text(
            title,
            textAlign: TextAlign.center,
            style: MiroText.bodyStrong.copyWith(fontWeight: FontWeight.w900),
          ),
          Text(
            sub,
            textAlign: TextAlign.center,
            style: MiroText.label.copyWith(
              color: subColor,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
