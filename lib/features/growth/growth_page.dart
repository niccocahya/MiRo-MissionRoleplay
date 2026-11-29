import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/constants/skills.dart';
import '../../core/game/skill_growth.dart';
import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../core/utils/miro_date.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/charts/skill_radar.dart';
import '../../shared/widgets/kid_avatar.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_controls.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_list.dart';
import '../../shared/widgets/miro_progress.dart';
import '../adventure/adventure_providers.dart';
import '../adventure/labels.dart';
import '../badges/badge_providers.dart';
import 'growth_report.dart';
import 'widgets/growth_sections.dart';

/// Poin skill total satu anak.
final skillTotalsProvider = FutureProvider.family<Map<String, int>, String>(
  (ref, id) => ref.watch(progressRepositoryProvider).skillTotals(id),
);

/// Perkembangan anak (HANDOFF 20): level + XP, Minggu/Bulan, radar 5
/// keahlian, insight, daftar keahlian dengan kenaikan, laporan PDF (B11).
class GrowthPage extends ConsumerStatefulWidget {
  const GrowthPage({super.key, required this.child});

  final ChildProfile child;

  @override
  ConsumerState<GrowthPage> createState() => _GrowthPageState();
}

class _GrowthPageState extends ConsumerState<GrowthPage> {
  bool _month = false;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final k = widget.child;
    final lv = k.level;
    final today = MiroDate.dayOf(ref.watch(clockProvider)());
    final since = _month
        ? DateTime.utc(today.year, today.month)
        : MiroDate.weekStart(today);
    final totals = ref.watch(skillTotalsProvider(k.id));
    final ach = ref.watch(childAchievementsProvider(k.id));

    Widget body;
    if (totals.hasError || ach.hasError) {
      body = MiroErrorView(
        onRetry: () {
          ref.invalidate(skillTotalsProvider(k.id));
          ref.invalidate(childAchievementsProvider(k.id));
        },
      );
    } else if (!totals.hasValue || !ach.hasValue) {
      body = const MiroSkeleton(height: 256, radius: MiroRadius.xl);
    } else {
      final g = skillGrowth(
        skills: kSkillKeys,
        totals: totals.value!,
        events: [
          for (final l in ach.value!.logs)
            if (l.completedAt != null)
              SkillEvent(
                at: l.completedAt!,
                skills: l.earnedSkills,
                roleId: l.roleId,
              ),
        ],
        since: since,
      );
      body = GrowthSections(
        child: k,
        growth: g,
        nowLabel:
            _month ? context.monthName(today.month) : context.tr('growth.week'),
        prevLabel: _month
            ? context.monthName(today.month == 1 ? 12 : today.month - 1)
            : context.tr('growth.prevWeek'),
        radar: (labels, fill) => SkillRadar(
          labels: labels,
          now: [for (final s in kSkillKeys) g.now[s]!],
          before: [for (final s in kSkillKeys) g.before[s]!],
          fill: fill,
          semanticsLabel:
              context.tr('growth.radarLabel', args: {'name': k.name}),
        ),
      );
    }

    return MiroScaffold(
      header: MiroPageHeader(
        title: context.tr('growth.title'),
        onBack: () => context.pop(),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              KidAvatar(child: k, size: 56),
              const SizedBox(width: MiroSpace.x4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(k.name, style: MiroText.h2)),
                        Text(
                          context.tr('growth.level', args: {'n': lv.level}),
                          style: MiroText.label.copyWith(
                            color: MiroColors.amber800,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    MiroProgressBar(value: lv.progress, height: 10),
                    const SizedBox(height: 6),
                    Text(
                      context.tr(
                        'growth.xp',
                        args: {
                          'done': lv.xpIntoLevel,
                          'total': lv.xpForNext,
                          'next': lv.level + 1,
                        },
                      ),
                      style: MiroText.label.copyWith(color: MiroColors.ink2),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: MiroSpace.x4),
          MiroSegmented<bool>(
            options: [
              (false, context.tr('growth.week')),
              (true, context.tr('growth.month')),
            ],
            value: _month,
            onChanged: (v) => setState(() => _month = v),
          ),
          const SizedBox(height: MiroSpace.x4),
          body,
          const SizedBox(height: MiroSpace.x5),
          MiroListGroup(
            children: [
              MiroListRow(
                icon: PhosphorIcons.medal(PhosphorIconsStyle.bold),
                title: context.tr('growth.badges'),
                onTap: () => context.push(Routes.badges, extra: k),
              ),
            ],
          ),
          const SizedBox(height: MiroSpace.x4),
          MiroButton(
            label: context.tr('growth.report'),
            variant: MiroButtonVariant.secondary,
            icon: PhosphorIcons.filePdf(PhosphorIconsStyle.bold),
            loading: _busy,
            onPressed: !ach.hasValue || !totals.hasValue
                ? null
                : () async {
                    setState(() => _busy = true);
                    final ok = await exportGrowthReport(
                      context: context,
                      child: k,
                      totals: totals.value!,
                      achievements: ach.value!,
                      streak:
                          ref.read(streakViewProvider).value?.state.count ?? 0,
                      period: _month
                          ? context.tr('growth.month')
                          : context.tr('growth.week'),
                      since: since,
                    );
                    if (!mounted) return;
                    setState(() => _busy = false);
                    if (!ok) {
                      showMiroToast(
                        this.context,
                        this.context.tr('growth.reportFailed'),
                      );
                    }
                  },
          ),
        ],
      ),
    );
  }
}
