import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/app_info.dart';
import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/router/routes.dart';
import '../../core/services/crash_reporting.dart';
import '../../core/theme/miro_tokens.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/mascot/mascot.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_chip.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_text_link.dart';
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
      onBack: () => context.go(Routes.moreChildren),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: MiroSpace.x3),
          Semantics(
            header: true,
            child: Text(
              context.tr('goal.question',
                  args: {'name': name.isEmpty ? '' : name},),
              style: MiroText.h2,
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
                      tone: MiroPillTone.green,)
                  : null,
            ),
            const SizedBox(height: 10),
          ],
          Text(context.tr('goal.note'), style: MiroText.caption),
          const SizedBox(height: MiroSpace.x4),
        ],
      ),
      footer: MiroStickyFooter(
        primary: MiroButton(
            label: context.tr('common.next'), loading: _busy, onPressed: _next,),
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
          color: selected ? MiroColors.coral500 : MiroColors.navy100,
          borderRadius: BorderRadius.circular(MiroRadius.md),
        ),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('$minutes',
                  style: MiroText.title.copyWith(
                      color: selected ? MiroColors.white : MiroColors.ink,
                      height: 1,),),
              Text(context.tr('goal.minutes'),
                  style: MiroText.small.copyWith(
                      color: selected ? MiroColors.white : MiroColors.ink3,),),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pilihan jam pengingat (PRD F13).
const kReminderTimes = [
  ('07.00', 'morning'),
  ('16.30', 'afternoon'),
  ('19.00', 'evening'),
];

/// Kunci pengaturan pengingat (dibaca layar Pengaturan 37).
const kReminderEnabledKey = 'reminder.enabled';
const kReminderTimeKey = 'reminder.time';

/// Izin notifikasi (28). Menyimpan pilihan dan jam pengingat. Dialog izin OS
/// dan penjadwalan push butuh paket notifikasi di luar daftar izin
/// (CLAUDE.md), jadi menunggu keputusan Nic (lihat docs/PROGRESS.md).
class NotificationsPermissionPage extends ConsumerStatefulWidget {
  const NotificationsPermissionPage({super.key});

  @override
  ConsumerState<NotificationsPermissionPage> createState() =>
      _NotificationsPermissionPageState();
}

class _NotificationsPermissionPageState
    extends ConsumerState<NotificationsPermissionPage> {
  int _time = 1;

  Future<void> _finish({required bool allow}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kReminderEnabledKey, allow);
    await prefs.setString(kReminderTimeKey, kReminderTimes[_time].$1);
    if (mounted) context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    final name = ref.watch(setupDraftProvider.select((d) => d.name.trim()));
    return OnboardingShell(
      step: OnboardingSteps.notifications,
      steps: OnboardingSteps.total,
      onBack: () => context.go(Routes.dailyGoal),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: MiroSpace.x3),
          ScreenHero(
            title: context.tr('notif.title'),
            body: context.tr('notif.body'),
            illustration: const MascotImage(
                pose: MascotPose.wave, height: 120, width: 98, float: true,),
          ),
          const SizedBox(height: MiroSpace.x4),
          Text(context.tr('notif.preview'), style: MiroText.label),
          const SizedBox(height: 6),
          MiroBanner(
            tone: MiroBannerTone.cream,
            title: kAppName,
            message: context.tr('notif.previewText',
                args: {'name': name.isEmpty ? '' : name},),
          ),
          const SizedBox(height: MiroSpace.x4),
          Text(context.tr('notif.time'), style: MiroText.label),
          const SizedBox(height: 6),
          for (var i = 0; i < kReminderTimes.length; i++) ...[
            RadioCard(
              title: kReminderTimes[i].$1,
              subtitle: context.tr('notif.${kReminderTimes[i].$2}'),
              selected: _time == i,
              onTap: () => setState(() => _time = i),
            ),
            const SizedBox(height: MiroSpace.x2),
          ],
          const SizedBox(height: MiroSpace.x3),
        ],
      ),
      footer: MiroStickyFooter(
        primary: MiroButton(
            label: context.tr('notif.allow'),
            onPressed: () => _finish(allow: true),),
        secondary: MiroTextLink(
          label: context.tr('common.later'),
          tone: MiroTextLinkTone.ink,
          onPressed: () => _finish(allow: false),
        ),
      ),
    );
  }
}

/// Setup kelas (29): pengganti sementara sampai Fase 7.
class ClassSetupPlaceholderPage extends StatelessWidget {
  const ClassSetupPlaceholderPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MiroScaffold(
      background: MiroColors.sky300,
      backgroundDecoration: const MoodBackground(),
      body: Center(
        child: MiroEmptyState(
          illustration:
              const MascotImage(pose: MascotPose.teacherWin, height: 140),
          title: context.tr('class.placeholderTitle'),
          body: context.tr('class.placeholderBody'),
          actionLabel: context.tr('class.placeholderCta'),
          onAction: () => context.go(Routes.home),
        ),
      ),
    );
  }
}
