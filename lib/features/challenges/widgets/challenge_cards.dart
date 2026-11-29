import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/game/quests.dart';
import '../../../core/l10n/tr.dart';
import '../../../core/theme/miro_tokens.dart';
import '../../../shared/icons/game_icons.dart';
import '../../../shared/widgets/miro_card.dart';
import '../../../shared/widgets/miro_progress.dart';

/// Ikon + warna latar per jenis tantangan.
(IconData, Color, Color) questLook(QuestKind k) => switch (k) {
      QuestKind.completeMissions => (
          PhosphorIcons.mapTrifold(PhosphorIconsStyle.bold),
          MiroColors.sky700,
          MiroColors.sky50,
        ),
      QuestKind.addPhotos => (
          PhosphorIcons.camera(PhosphorIconsStyle.bold),
          MiroColors.coral700,
          MiroColors.coral100,
        ),
      QuestKind.playTogether || QuestKind.groupWork => (
          PhosphorIcons.usersThree(PhosphorIconsStyle.bold),
          MiroRole.teacher.lip,
          MiroRole.teacher.soft,
        ),
      QuestKind.newRoleThisWeek => (
          PhosphorIcons.compass(PhosphorIconsStyle.bold),
          MiroColors.green700,
          MiroColors.green50,
        ),
    };

/// "+10" dengan ikon ikan.
class FishReward extends StatelessWidget {
  const FishReward({super.key, required this.fish, this.light = false});

  final int fish;
  final bool light;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.tr('quest.reward', args: {'n': fish}),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const FishIcon(size: 18),
          const SizedBox(width: 4),
          Text(
            '+$fish',
            style: MiroText.cardTitle.copyWith(
              color: light ? MiroColors.amber500 : MiroColors.amber800,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu satu tantangan harian (10).
class QuestCard extends StatelessWidget {
  const QuestCard({super.key, required this.quest, required this.progress});

  final Quest quest;
  final int progress;

  @override
  Widget build(BuildContext context) {
    final (icon, ink, soft) = questLook(quest.kind);
    final done = progress >= quest.target;
    final kind = quest.kind.name;
    return MiroCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 50,
            height: 50,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: soft,
                    borderRadius: BorderRadius.circular(MiroRadius.md),
                  ),
                  child: Icon(icon, color: ink, size: 24),
                ),
                if (done)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: MiroColors.green500,
                        shape: BoxShape.circle,
                        border: Border.all(color: MiroColors.white, width: 2),
                      ),
                      child: Icon(
                        PhosphorIcons.check(PhosphorIconsStyle.bold),
                        size: 12,
                        color: MiroColors.white,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: MiroSpace.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('quest.$kind'), style: MiroText.cardTitle),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: MiroProgressBar(
                        value: progress / quest.target,
                        color: MiroColors.green500,
                        height: 8,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      context.tr(
                        'quest.progress',
                        args: {'n': progress, 'total': quest.target},
                      ),
                      style: MiroText.label.copyWith(
                        color: MiroColors.green700,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: MiroSpace.x3),
          FishReward(fish: quest.fish),
        ],
      ),
    );
  }
}

/// Tantangan mingguan "Coba 3 peran minggu ini" (kartu navy).
class WeeklyCard extends StatelessWidget {
  const WeeklyCard({super.key, required this.roles});

  final int roles;

  @override
  Widget build(BuildContext context) {
    const target = 3;
    return MiroCard(
      variant: MiroCardVariant.navy,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: MiroColors.navy700,
              borderRadius: BorderRadius.circular(MiroRadius.md),
            ),
            child: Icon(
              PhosphorIcons.shieldCheck(PhosphorIconsStyle.bold),
              color: MiroColors.sky300,
            ),
          ),
          const SizedBox(width: MiroSpace.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr('weekly.title'),
                        style: MiroText.cardTitle
                            .copyWith(color: MiroColors.white),
                      ),
                    ),
                    const FishReward(fish: 50, light: true),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: MiroProgressBar(
                        value: roles / target,
                        color: MiroColors.sky400,
                        track: MiroColors.navy700,
                        height: 8,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      context.tr(
                        'quest.progress',
                        args: {'n': roles.clamp(0, target), 'total': target},
                      ),
                      style: MiroText.label.copyWith(
                        color: MiroColors.sky200,
                        fontWeight: FontWeight.w900,
                      ),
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
