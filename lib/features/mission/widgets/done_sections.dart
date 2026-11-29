import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/constants/skills.dart';
import '../../../core/game/badges.dart';
import '../../../core/game/xp.dart';
import '../../../core/l10n/tr.dart';
import '../../../core/providers/data_providers.dart';
import '../../../core/theme/miro_tokens.dart';
import '../../../data/models/models.dart';
import '../../../data/repositories/repositories.dart';
import '../../../shared/icons/game_icons.dart';
import '../../../shared/widgets/celebrate/stat_tile.dart';
import '../../../shared/widgets/kid_avatar.dart';
import '../../../shared/widgets/miro_avatar.dart';
import '../../../shared/widgets/miro_card.dart';
import '../../../shared/widgets/miro_chip.dart';
import '../../adventure/adventure_providers.dart';
import '../../adventure/labels.dart';
import '../mission_run_controller.dart';

/// Isi layar Perayaan (HANDOFF 5) dengan urutan kemunculan: 3 tile, kartu
/// target dan streak, lalu poin keahlian.
class DoneSummary extends ConsumerWidget {
  const DoneSummary({
    super.key,
    required this.run,
    required this.result,
    required this.players,
    required this.names,
    required this.rise,
  });

  final MissionRunDraft run;
  final MissionRunResult result;
  final List<ChildProfile> players;
  final String names;
  final Widget Function(Widget child, Duration delay) rise;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = run.mission;
    // Kelas: XP ke kelas (misi + foto); refleksi ditambahkan saat disimpan.
    final xp = run.isClass
        ? xpForRun(
            missionXp: m.xpReward,
            isCapstone: m.isCapstone,
            hasPhoto: run.photos.isNotEmpty,
          ).total
        : result.xpShown;
    final s = result.streakAfter;
    final replay = result.participants.every((p) => p.isReplay);
    final badge = run.isClass ? null : _badgeProgress(context, ref);

    final tiles = [
      StatTile(
        label: context.tr('done.xp'),
        color: MiroColors.amber500,
        lipColor: MiroColors.amber600,
        child: _iconValue(
          PhosphorIcons.star(PhosphorIconsStyle.fill),
          MiroColors.amber500,
          '+$xp',
        ),
      ),
      StatTile(
        label: context.tr('done.play'),
        color: MiroColors.sky400,
        lipColor: MiroColors.sky700,
        child: _iconValue(
          PhosphorIcons.timer(PhosphorIconsStyle.bold),
          MiroColors.sky700,
          context.tr('done.minutes', args: {'n': m.durationMinutes}),
        ),
      ),
      StatTile(
        label: context.tr('done.people'),
        color: MiroColors.coral500,
        lipColor: MiroColors.coral700,
        semanticsLabel: '${context.tr('done.people')}: $names',
        child: run.isClass
            ? Text(
                context.tr('done.peopleCount', args: {'n': run.attendees}),
                style: MiroText.h3,
              )
            : AvatarStack(
                size: 34,
                avatars: [
                  for (final k in players)
                    KidAvatar(child: k, size: 34, border: true),
                ],
              ),
      ),
    ];

    return Semantics(
      liveRegion: true,
      label: context.tr('done.announce', args: {'xp': xp, 'n': s.count}),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (var i = 0; i < tiles.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: rise(tiles[i], Duration(milliseconds: 900 + i * 120)),
                ),
              ],
            ],
          ),
          const SizedBox(height: MiroSpace.x4),
          rise(_streakCard(context), const Duration(milliseconds: 1600)),
          const SizedBox(height: MiroSpace.x4),
          rise(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (replay)
                  Text(
                    context.tr('done.replay'),
                    style: MiroText.label.copyWith(color: MiroColors.navy700),
                  )
                else ...[
                  Text(
                    context.tr('done.skillsFor', args: {'names': names}),
                    style: MiroText.cardTitle,
                  ),
                  const SizedBox(height: MiroSpace.x2),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final e in m.skillsReward.entries)
                        MiroPill(
                          label: context.tr(
                            'detail.skill',
                            args: {
                              'skill': context.skillLabel(e.key),
                              'n': e.value,
                            },
                          ),
                          icon: skillIcon(e.key),
                          tone: MiroPillTone.sky,
                          size: MiroPillSize.l,
                        ),
                      if (badge != null)
                        MiroPill(
                          label: badge,
                          tone: MiroPillTone.amber,
                          size: MiroPillSize.l,
                          outlined: true,
                        ),
                    ],
                  ),
                ],
              ],
            ),
            const Duration(milliseconds: 1800),
          ),
        ],
      ),
    );
  }

  Widget _iconValue(IconData icon, Color color, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 6),
          Text(text, style: MiroText.h3),
        ],
      );

  Widget _streakCard(BuildContext context) {
    final met = result.streakAfter.todayMet;
    return MiroCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 18, 14),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            height: 44,
            child: met
                ? const StreakCrystal(size: 40)
                : CircularProgressIndicator(
                    value: result.streakAfter.todayMinutes /
                        result.streakAfter.goal,
                    strokeWidth: 5,
                    color: MiroColors.coral500,
                    backgroundColor: MiroColors.navy100,
                  ),
          ),
          const SizedBox(width: MiroSpace.x4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  met
                      ? context.tr('done.goalMet')
                      : context.tr(
                          'done.goalProgress',
                          args: {
                            'done': result.streakAfter.todayMinutes,
                            'goal': result.streakAfter.goal,
                          },
                        ),
                  style: MiroText.title,
                ),
                Text(
                  met
                      ? context.tr(
                          'done.streakUp',
                          args: {'n': result.streakAfter.count},
                        )
                      : context.tr(
                          'done.goalLeft',
                          args: {'left': result.streakAfter.minutesLeft},
                        ),
                  style: MiroText.label.copyWith(color: MiroColors.ink2),
                ),
              ],
            ),
          ),
          Text(
            '${result.streakAfter.count}',
            style: MiroText.h2.copyWith(color: MiroColors.sky700),
          ),
        ],
      ),
    );
  }

  /// "Lencana "Koki Rajin" 3/10" untuk anak pertama.
  String? _badgeProgress(BuildContext context, WidgetRef ref) {
    if (players.isEmpty) return null;
    final roleId = run.mission.roleId;
    final def =
        kTieredBadges.where((d) => d.id == '${roleId}_diligent').firstOrNull;
    final missions = ref.watch(roleMissionsProvider(roleId)).value;
    final done = ref.watch(missionProgressProvider).value;
    if (def == null || missions == null || done == null) return null;
    final ids = {for (final m in missions) m.id};
    final first = players.first.id;
    final before =
        (done.completed[first] ?? const <String>{}).where(ids.contains).length;
    final isReplay = result.participants
        .where((p) => p.childId == first)
        .any((p) => p.isReplay);
    final count = before + (isReplay ? 0 : 1);
    final target = def.nextTarget(count);
    if (target == null) return null;
    final title = context.tr('badge.${def.id}.title');
    return context.tr(
      'done.badgeProgress',
      args: {'badge': title, 'n': count, 'total': target},
    );
  }
}
