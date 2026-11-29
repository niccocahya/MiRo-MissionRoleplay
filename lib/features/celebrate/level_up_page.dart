import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/game/mission_run.dart';
import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/models/models.dart';
import '../../shared/icons/game_icons.dart';
import '../../shared/widgets/miro_card.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/layout/miro_nav.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_progress.dart';
import '../../shared/widgets/motion/miro_motion.dart';
import '../mission/mission_run_controller.dart';

/// Jumlah misi selesai dan peran yang dicoba satu anak (21).
final childPlayStatsProvider =
    FutureProvider.family<(int, int), String>((ref, childId) async {
  final repo = ref.watch(missionRepositoryProvider);
  final done = (await repo.completedMissionIds([childId]))[childId] ?? {};
  var roles = 0;
  for (final r in await repo.roles()) {
    final ids = {for (final m in await repo.missionsForRole(r.id)) m.id};
    if (ids.any(done.contains)) roles++;
  }
  return (done.length, roles);
});

/// Level naik (HANDOFF 21). Satu layar per anak yang naik level, lalu
/// Lencana baru (jika ada) atau Beranda.
class LevelUpPage extends ConsumerStatefulWidget {
  const LevelUpPage({super.key});

  @override
  ConsumerState<LevelUpPage> createState() => _LevelUpPageState();
}

class _LevelUpPageState extends ConsumerState<LevelUpPage> {
  int _i = 0;

  Future<void> _next(int total) async {
    if (_i < total - 1) {
      setState(() => _i++);
      return;
    }
    final saved = ref.read(missionRunProvider)?.saved;
    if (saved != null && saved.badges.isNotEmpty) {
      context.pushReplacement(Routes.newBadge);
      return;
    }
    context.go(Routes.adventure);
    await ref.read(missionRunProvider.notifier).discard();
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(missionRunProvider)?.saved;
    if (saved == null) return const SizedBox.shrink();
    final ups = <ParticipantResult>[
      for (final p in saved.participants)
        if (p.leveledUp) p,
    ];
    if (ups.isEmpty) return const SizedBox.shrink();
    final p = ups[_i.clamp(0, ups.length - 1)];
    final kids = ref.watch(childrenProvider).value ?? const <ChildProfile>[];
    final name = kids.where((k) => k.id == p.childId).firstOrNull?.name ?? '';
    final stats = ref.watch(childPlayStatsProvider(p.childId)).value;
    final lv = p.levelAfter;
    final badges = saved.badges[p.childId]?.length ?? 0;

    // Desain 21: kartu putih, angka 24 di atas label; lencana baru krem.
    Widget tile(String label, String value, {bool highlight = false}) =>
        MiroCard(
          variant: highlight ? MiroCardVariant.cream : MiroCardVariant.surface,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Semantics(
            label: '$value $label',
            excludeSemantics: true,
            child: Column(
              children: [
                Text(value, style: MiroText.h2),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: MiroText.small.copyWith(color: MiroColors.ink2),
                ),
              ],
            ),
          ),
        );

    return CelebrationLayout(
      visual: Column(
        children: [
          const MiroPopIn(child: CrownIcon(width: 88)),
          const SizedBox(height: 4),
          MiroPopIn(
            delay: MiroMotion.staggerLoose,
            child: Container(
              width: 132,
              padding: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: MiroColors.navy950,
                borderRadius: BorderRadius.circular(MiroRadius.levelBox),
              ),
              child: Container(
                height: 124,
                decoration: BoxDecoration(
                  color: MiroColors.navy900,
                  borderRadius: BorderRadius.circular(MiroRadius.levelBox),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      context.tr('level.label'),
                      style: MiroText.title.copyWith(color: MiroColors.sky300),
                    ),
                    Text(
                      '${lv.level}',
                      style: MiroText.display.copyWith(
                        color: MiroColors.white,
                        fontSize: 56,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      title: context.tr('level.title', args: {'name': name}),
      subtitle: stats == null
          ? null
          : context.tr(
              'level.body',
              args: {'xp': p.totalXpAfter, 'n': stats.$1, 'name': name},
            ),
      content: Column(
        children: [
          Row(
            children: [
              Expanded(
                child:
                    tile(context.tr('level.missions'), '${stats?.$1 ?? '-'}'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: tile(context.tr('level.roles'), '${stats?.$2 ?? '-'}'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: tile(
                  context.tr('level.badges'),
                  '+$badges',
                  highlight: badges > 0,
                ),
              ),
            ],
          ),
          const SizedBox(height: MiroSpace.x5),
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('level.next', args: {'n': lv.level + 1}),
                  style: MiroText.title,
                ),
              ),
              Text(
                context.tr(
                  'level.nextXp',
                  args: {'done': lv.xpIntoLevel, 'total': lv.xpForNext},
                ),
                style: MiroText.label.copyWith(color: MiroColors.navy700),
              ),
            ],
          ),
          const SizedBox(height: MiroSpace.x2),
          MiroProgressBar(value: lv.progress, track: MiroColors.white),
        ],
      ),
      footer: MiroStickyFooter(
        primary: MiroButton(
          label: context.tr('done.continue'),
          variant: MiroButtonVariant.dark,
          onPressed: () => _next(ups.length),
        ),
      ),
    );
  }
}
