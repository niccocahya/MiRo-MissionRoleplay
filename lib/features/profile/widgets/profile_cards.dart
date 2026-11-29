import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/game/week_summary.dart';
import '../../../core/l10n/tr.dart';
import '../../../core/providers/data_providers.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/miro_tokens.dart';
import '../../../core/utils/miro_date.dart';
import '../../../data/models/models.dart';
import '../../../shared/icons/game_icons.dart';
import '../../../shared/widgets/charts/week_bars.dart';
import '../../../shared/widgets/kid_avatar.dart';
import '../../../shared/widgets/miro_card.dart';
import '../../../shared/widgets/miro_progress.dart';
import '../../adventure/labels.dart';

/// Kartu Profil (HANDOFF 6): jam main bulan ini, minggu ini, kartu anak.
class ProfileMonthCard extends StatelessWidget {
  const ProfileMonthCard({
    super.key,
    required this.summary,
    required this.streak,
    required this.kids,
  });

  final PlaySummary summary;
  final int streak;
  final int kids;

  @override
  Widget build(BuildContext context) {
    final m = summary.monthMinutes;
    final label = MiroText.label.copyWith(
      color: MiroColors.amber900,
      fontWeight: FontWeight.w900,
    );
    return MiroCard(
      variant: MiroCardVariant.cream,
      radius: MiroRadius.xxl,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            m >= 60
                ? context.tr('profile.hours', args: {'n': m ~/ 60})
                : context.tr('profile.minutesMonth', args: {'n': m}),
            style: MiroText.h3,
          ),
          const SizedBox(height: MiroSpace.x2),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const StreakCrystal(size: 18),
                  const SizedBox(width: 6),
                  Text(
                    context.tr('profile.streak', args: {'n': streak}),
                    style: label,
                  ),
                ],
              ),
              Text(
                context.tr('profile.missions', args: {'n': summary.sessions}),
                style: label,
              ),
              Text(context.tr('profile.kids', args: {'n': kids}), style: label),
            ],
          ),
        ],
      ),
    );
  }
}

class ProfileWeekCard extends ConsumerWidget {
  const ProfileWeekCard({
    super.key,
    required this.summary,
  });

  final PlaySummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = MiroDate.dayOf(ref.watch(clockProvider)());
    final days = context.tr('date.weekdays').split(',');
    final best = summary.bestDay;
    final role = summary.topRole;
    return MiroCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(context.tr('profile.week'), style: MiroText.title),
              ),
              Text(
                context
                    .tr('profile.weekMinutes', args: {'n': summary.weekTotal}),
                style: MiroText.label.copyWith(color: MiroColors.ink2),
              ),
            ],
          ),
          const SizedBox(height: MiroSpace.x4),
          WeekBars(minutes: summary.weekMinutes, todayIndex: today.weekday - 1),
          const SizedBox(height: MiroSpace.x3),
          Text(
            best == null || role == null
                ? context.tr('profile.weekEmpty')
                : context.tr(
                    'profile.weekInsight',
                    args: {'day': days[best], 'role': context.roleFull(role)},
                  ),
            style: MiroText.label.copyWith(color: MiroColors.ink2),
          ),
        ],
      ),
    );
  }
}

class ProfileChildCard extends StatelessWidget {
  const ProfileChildCard({
    super.key,
    required this.child,
  });

  final ChildProfile child;

  @override
  Widget build(BuildContext context) {
    final lv = child.level;
    return MiroCard(
      onTap: () => context.push(Routes.growth, extra: child),
      semanticsLabel: context.tr(
        'profile.childLabel',
        args: {'name': child.name, 'level': lv.level},
      ),
      child: Row(
        children: [
          KidAvatar(child: child, size: 52),
          const SizedBox(width: MiroSpace.x4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(child.name, style: MiroText.title)),
                    Text(
                      context.tr('profile.level', args: {'n': lv.level}),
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
                    'profile.childXp',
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
    );
  }
}
