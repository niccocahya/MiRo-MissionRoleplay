import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/constants/skills.dart';
import '../../core/game/class_stats.dart';
import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../core/utils/miro_date.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_card.dart';
import '../../shared/widgets/miro_chip.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_progress.dart';
import '../adventure/adventure_providers.dart';
import '../adventure/labels.dart';
import '../growth/widgets/growth_sections.dart' show skillColor;
import 'teacher_home.dart';
import 'widgets/class_stats_empty.dart';

/// Statistik kelas (HANDOFF 30) dan belum cukup data (53). Hanya agregat;
/// tersembunyi sampai 3 sesi agar angka tidak bisa menunjuk satu anak.
class ClassStatsPage extends ConsumerWidget {
  const ClassStatsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final klass = ref.watch(activeClassProvider).value;
    final runs = klass == null ? null : ref.watch(classRunsProvider(klass.id));
    final list = runs?.value;
    final stats = list == null
        ? null
        : aggregateClassStats([for (final r in list) r.session]);
    final today = MiroDate.dayOf(ref.watch(clockProvider)());
    final month = context.monthName(today.month);

    return MiroScaffold(
      header: MiroPageHeader(
        title: stats == null && list != null
            ? context.tr('statsEmpty.title', args: {'class': klass?.name ?? ''})
            : context.tr('stats.title'),
        onBack: () => context.pop(),
      ),
      footer: stats == null && list != null
          ? MiroStickyFooter(
              primary: MiroButton(
                label: context.tr('statsEmpty.cta'),
                onPressed: () => context.go(Routes.adventure),
              ),
            )
          : null,
      body: switch (runs) {
        null => const SizedBox.shrink(),
        AsyncError() => MiroErrorView(
            onRetry: () => ref.invalidate(classRunsProvider(klass!.id)),
          ),
        AsyncData(:final value) => stats == null
            ? ClassStatsNotEnough(done: value.length)
            : _Stats(
                stats: stats,
                sub: context.tr(
                  'stats.sub',
                  args: {'class': klass!.name, 'month': month},
                ),
              ),
        _ => const MiroSkeleton(height: 200, radius: MiroRadius.xl),
      },
    );
  }
}

class _Stats extends ConsumerWidget {
  const _Stats({required this.stats, required this.sub});

  final ClassStats stats;
  final String sub;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roles = ref.watch(rolesProvider).value ?? const <RoleData>[];
    final maxSkill =
        stats.skillCoverage.values.fold<int>(1, (a, b) => a > b ? a : b);
    final unplayed = stats.unplayedRoles([for (final r in roles) r.id]);

    Widget tile(String v, String l) => Expanded(
          child: MiroCard(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(v, style: MiroText.h2),
                Text(l, style: MiroText.label.copyWith(color: MiroColors.ink2)),
              ],
            ),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(sub, style: MiroText.label.copyWith(color: MiroColors.ink2)),
        const SizedBox(height: MiroSpace.x3),
        Row(
          children: [
            tile('${stats.sessions}', context.tr('stats.sessions')),
            const SizedBox(width: 10),
            tile('${stats.totalMinutes}', context.tr('stats.minutes')),
            const SizedBox(width: 10),
            tile(
              stats.averageAttendance.round().toString(),
              context.tr('stats.attendance'),
            ),
          ],
        ),
        const SizedBox(height: MiroSpace.x5),
        Text(context.tr('stats.skills'), style: MiroText.h3),
        const SizedBox(height: 4),
        Text(
          context.tr('stats.skillsNote'),
          style: MiroText.label.copyWith(color: MiroColors.ink2),
        ),
        const SizedBox(height: MiroSpace.x3),
        for (final s in kSkillKeys)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 100,
                  child: Text(context.skillLabel(s), style: MiroText.title),
                ),
                Expanded(
                  child: MiroProgressBar(
                    value: (stats.skillCoverage[s] ?? 0) / maxSkill,
                    color: skillColor(s),
                    height: 10,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: MiroSpace.x5),
        Row(
          children: [
            Expanded(
              child: Text(context.tr('stats.roles'), style: MiroText.h3),
            ),
            Text(
              context.tr('stats.roleSessions', args: {'n': stats.sessions}),
              style: MiroText.label.copyWith(color: MiroColors.ink2),
            ),
          ],
        ),
        const SizedBox(height: MiroSpace.x2),
        for (final r in roles)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(context.roleShort(r), style: MiroText.bodyStrong),
                ),
                MiroPill(
                  label: context.tr(
                    'stats.roleSessions',
                    args: {'n': stats.roleCounts[r.id] ?? 0},
                  ),
                  role: roleColor(r.id),
                ),
              ],
            ),
          ),
        if (unplayed.isNotEmpty) ...[
          const SizedBox(height: MiroSpace.x3),
          MiroBanner(
            icon: PhosphorIcons.lightbulb(PhosphorIconsStyle.bold),
            message: context.tr(
              'stats.unplayed',
              args: {'role': context.roleFull(unplayed.first)},
            ),
          ),
        ],
      ],
    );
  }
}
