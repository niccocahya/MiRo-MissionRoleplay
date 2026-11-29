import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/constants/skills.dart';
import '../../../core/l10n/tr.dart';
import '../../../core/theme/miro_tokens.dart';
import '../../../data/models/models.dart';
import '../../../shared/widgets/kid_avatar.dart';
import '../../../shared/widgets/mascot/mascot.dart';
import '../../../shared/widgets/miro_card.dart';
import '../../../shared/widgets/miro_chip.dart';
import '../../../shared/widgets/miro_pressable.dart';
import '../../../shared/widgets/motion/miro_motion.dart';
import '../../adventure/labels.dart';

/// Kartu ringkasan misi di atas Pilih peserta (03).
class MissionSummaryCard extends StatelessWidget {
  const MissionSummaryCard({
    super.key,
    required this.mission,
    required this.role,
  });

  final MissionData mission;
  final MiroRole role;

  @override
  Widget build(BuildContext context) {
    final m = mission;
    final lang = MiroLocaleScope.langOf(context);
    return MiroCard(
      variant: MiroCardVariant.tinted,
      role: role,
      padding: const EdgeInsets.fromLTRB(18, 14, 8, 0),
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
                    context.roleFull(m.roleId),
                    style: MiroText.label.copyWith(
                      color: MiroColors.navy700,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(m.title(lang), style: MiroText.h3),
                  const SizedBox(height: 6),
                  MiroPill(
                    label: context.tr(
                      'home.minutes',
                      args: {'n': m.durationMinutes},
                    ),
                  ),
                ],
              ),
            ),
          ),
          MascotImage(
            pose: MascotPose.winFor(role),
            height: 104,
            width: 84,
          ),
        ],
      ),
    );
  }
}

/// Hadiah per anak peserta (03): XP + poin keahlian.
class RewardSummary extends StatelessWidget {
  const RewardSummary({super.key, required this.mission});

  final MissionData mission;

  @override
  Widget build(BuildContext context) {
    final m = mission;
    return MiroCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.tr('participants.reward'), style: MiroText.cardTitle),
          const SizedBox(height: MiroSpace.x3),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              MiroPill(
                label: context.tr(
                  'participants.xp',
                  args: {'n': m.xpReward},
                ),
                tone: MiroPillTone.amber,
                size: MiroPillSize.l,
                icon: PhosphorIcons.star(PhosphorIconsStyle.fill),
              ),
              for (final e in m.skillsReward.entries)
                MiroPill(
                  label: context.tr(
                    'detail.skill',
                    args: {
                      'skill': context.skillLabel(e.key),
                      'n': e.value,
                    },
                  ),
                  tone: MiroPillTone.sky,
                  size: MiroPillSize.l,
                  icon: skillIcon(e.key),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Kartu anak di Pilih peserta (DESIGN_SYSTEM §7.14).
class ParticipantCard extends StatelessWidget {
  const ParticipantCard({
    super.key,
    required this.child,
    required this.selected,
    required this.onTap,
    this.minAge,
  });

  final ChildProfile child;
  final bool selected;
  final VoidCallback onTap;
  final int? minAge;

  @override
  Widget build(BuildContext context) {
    final young = minAge != null && child.age < minAge!;
    return MiroPressable(
      onTap: onTap,
      color: selected ? MiroColors.selected : MiroColors.surface,
      lipColor: selected ? MiroColors.coral500 : MiroColors.line,
      lip: MiroLip.card,
      radius: MiroRadius.xl,
      border: Border.all(
        color: selected ? MiroColors.coral500 : MiroColors.line,
        width: 2,
      ),
      selected: selected,
      semanticsLabel: '${child.name}, '
          '${context.tr('participants.age', args: {'n': child.age})}',
      excludeChildSemantics: true,
      padding: const EdgeInsets.fromLTRB(6, 14, 6, 14),
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              AnimatedScale(
                scale: selected ? 1.04 : 1,
                duration: MiroMotion.fast,
                child: KidAvatar(
                  child: child,
                  size: 76,
                  ring: selected ? MiroColors.coral500 : null,
                ),
              ),
              if (selected)
                Positioned(
                  right: -4,
                  bottom: -2,
                  child: MiroPopIn(
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: MiroColors.green500,
                        shape: BoxShape.circle,
                        border: Border.all(color: MiroColors.white, width: 2),
                      ),
                      child: Icon(
                        PhosphorIcons.check(PhosphorIconsStyle.bold),
                        size: 14,
                        color: MiroColors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: MiroSpace.x2),
          Text(
            child.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MiroText.title,
          ),
          Text(
            context.tr('participants.age', args: {'n': child.age}),
            style: MiroText.label.copyWith(color: MiroColors.ink2),
          ),
          if (young) ...[
            const SizedBox(height: 4),
            Text(
              context.tr('participants.ageChip', args: {'n': minAge}),
              textAlign: TextAlign.center,
              style: MiroText.small.copyWith(
                color: MiroColors.amber800,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
