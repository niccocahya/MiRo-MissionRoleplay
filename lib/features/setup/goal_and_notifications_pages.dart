import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_page_transition.dart';
import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/router/routes.dart';
import '../../core/services/crash_reporting.dart';
import '../../core/theme/miro_tokens.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/mascot/mascot_says.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_chip.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/radio_card.dart';
import 'setup_draft.dart';

/// Pilihan target harian (PRD F1): Santai 10, Rutin 15 (disarankan),
/// Serius 30, Penuh 45.
const kGoalOptions = [
  (10, 'santai'),
  (15, 'rutin'),
  (30, 'serius'),
  (45, 'penuh'),
];

/// Target harian (17). Disimpan ke akun (`parents.daily_goal_minutes`, atau
/// cadangan lokal sebelum migrasi 0001).
class DailyGoalPage extends ConsumerStatefulWidget {
  const DailyGoalPage({super.key});

  @override
  ConsumerState<DailyGoalPage> createState() => _DailyGoalPageState();
}

class _DailyGoalPageState extends ConsumerState<DailyGoalPage> {
  bool _busy = false;

  Future<void> _next() async {
    setState(() => _busy = true);
    try {
      await ref
          .read(accountRepositoryProvider)
          .setDailyGoal(ref.read(setupDraftProvider).dailyGoal);
      ref.invalidate(accountProvider);
      if (mounted) context.go(Routes.notifications);
    } catch (e, st) {
      unawaited(CrashReporting.report(e, st));
      if (mounted) showMiroToast(context, context.tr('auth.errGeneric'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(setupDraftProvider);
    final name = draft.name.trim();
    return OnboardingShell(
      step: OnboardingSteps.dailyGoal,
      steps: OnboardingSteps.total,
      onBack: () => context.goBack(Routes.moreChildren),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: MiroSpace.x3),
          MascotSays(
            text: context.tr(
              'goal.question',
              args: {'name': name.isEmpty ? '' : name},
            ),
          ),
          const SizedBox(height: MiroSpace.x4),
          for (final (min, id) in kGoalOptions) ...[
            RadioCard(
              title: context.tr('goal.$id'),
              subtitle: context.tr('goal.${id}Desc'),
              selected: draft.dailyGoal == min,
              onTap: () => ref.read(setupDraftProvider.notifier).setGoal(min),
              leading:
                  _MinuteBox(minutes: min, selected: draft.dailyGoal == min),
              trailing: min == 15
                  ? MiroPill(
                      label: context.tr('goal.recommended'),
                      tone: MiroPillTone.green,
                    )
                  // Desain 17: tanpa lingkaran radio.
                  : const SizedBox.shrink(),
            ),
            const SizedBox(height: 10),
          ],
          Text(context.tr('goal.note'), style: MiroText.caption),
          const SizedBox(height: MiroSpace.x4),
        ],
      ),
      footer: MiroStickyFooter(
        primary: MiroButton(
          label: context.tr('common.next'),
          loading: _busy,
          onPressed: _next,
        ),
      ),
    );
  }
}

class _MinuteBox extends StatelessWidget {
  const _MinuteBox({required this.minutes, required this.selected});

  final int minutes;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: selected ? 1.06 : 1,
      duration: MiroMotion.base,
      curve: MiroMotion.easePop,
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: selected ? MiroColors.coral500 : MiroColors.coral100,
          borderRadius: BorderRadius.circular(MiroRadius.md),
        ),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$minutes',
                style: MiroText.title.copyWith(
                  color: selected ? MiroColors.white : MiroColors.coral700,
                  height: 1,
                ),
              ),
              Text(
                context.tr('goal.minutes'),
                style: MiroText.small.copyWith(
                  fontSize: 11,
                  color: selected ? MiroColors.white : MiroColors.coral700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
