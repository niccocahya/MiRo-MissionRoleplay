import 'package:flutter/material.dart';

import '../../../core/constants/skills.dart';
import '../../../core/game/skill_growth.dart';
import '../../../core/l10n/tr.dart';
import '../../../core/theme/miro_tokens.dart';
import '../../../data/models/models.dart';
import '../../../shared/widgets/mascot/mascot.dart';
import '../../../shared/widgets/miro_card.dart';
import '../../../shared/widgets/miro_progress.dart';
import '../../adventure/labels.dart';

/// Warna khas tiap keahlian (bar di layar 20).
Color skillColor(String key) => switch (key) {
      'motoric' => MiroColors.sky500,
      'cognitive' => MiroColors.navy900,
      'creativity' => MiroRole.artist.base,
      'empathy' => MiroRole.teacher.base,
      _ => MiroRole.doctor.base,
    };

/// Radar + legenda, insight, dan daftar keahlian (HANDOFF 20).
class GrowthSections extends StatelessWidget {
  const GrowthSections({
    super.key,
    required this.child,
    required this.growth,
    required this.nowLabel,
    required this.prevLabel,
    required this.radar,
  });

  final ChildProfile child;
  final SkillGrowth growth;
  final String nowLabel;
  final String prevLabel;
  final Widget Function(List<String> labels, Color fill) radar;

  @override
  Widget build(BuildContext context) {
    final g = growth;
    final top = g.topSkill;
    final role = roleColor(g.topRole ?? 'chef');
    final maxV = [for (final s in kSkillKeys) g.now[s]!, 1]
        .reduce((a, b) => a > b ? a : b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MiroCard(
          child: Column(
            children: [
              radar(
                [for (final s in kSkillKeys) context.skillLabel(s)],
                role.base,
              ),
              const SizedBox(height: MiroSpace.x2),
              ExcludeSemantics(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: role.base.withValues(alpha: 0.25),
                        border: Border.all(color: MiroColors.navy900, width: 2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(nowLabel, style: MiroText.label),
                    const SizedBox(width: MiroSpace.x5),
                    Container(width: 18, height: 2, color: MiroColors.navy300),
                    const SizedBox(width: 6),
                    Text(prevLabel, style: MiroText.label),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: MiroSpace.x4),
        MiroCard(
          variant: MiroCardVariant.tinted,
          role: MiroRole.chef,
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        top == null
                            ? context.tr('growth.noneTitle')
                            : context.tr(
                                'growth.topTitle',
                                args: {'skill': context.skillLabel(top)},
                              ),
                        style: MiroText.cardTitle,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        top == null
                            ? context.tr(
                                'growth.noneBody',
                                args: {'name': child.name},
                              )
                            : context.tr(
                                'growth.topBody',
                                args: {
                                  'name': child.name,
                                  'n': g.missions,
                                  'weak': context
                                      .skillLabel(g.weakestSkill ?? top)
                                      .toLowerCase(),
                                },
                              ),
                        style:
                            MiroText.label.copyWith(color: MiroColors.sky700),
                      ),
                    ],
                  ),
                ),
              ),
              MascotImage(pose: MascotPose.winFor(role), height: 96, width: 76),
            ],
          ),
        ),
        const SizedBox(height: MiroSpace.x4),
        for (final s in kSkillKeys)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Semantics(
              label: '${context.skillLabel(s)} ${g.now[s]}, +${g.gains[s]}',
              excludeSemantics: true,
              child: Row(
                children: [
                  SizedBox(
                    width: 92,
                    child: Text(
                      context.skillLabel(s),
                      style:
                          MiroText.label.copyWith(fontWeight: FontWeight.w900),
                    ),
                  ),
                  Expanded(
                    child: MiroProgressBar(
                      value: g.now[s]! / maxV,
                      color: skillColor(s),
                      height: 10,
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      '+${g.gains[s]}',
                      textAlign: TextAlign.end,
                      style: MiroText.label.copyWith(
                        color: MiroColors.green700,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
