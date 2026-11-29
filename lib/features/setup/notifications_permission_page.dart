import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/router/app_page_transition.dart';
import '../../core/app_info.dart';
import '../../core/l10n/tr.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/mascot/mascot.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_pressable.dart';
import '../../shared/widgets/miro_text_link.dart';
import 'setup_draft.dart';

/// Pilihan jam pengingat (PRD F13).
const kReminderTimes = [
  ('07.00', 'morning'),
  ('16.30', 'afternoon'),
  ('19.00', 'evening'),
];

/// Kunci pengaturan pengingat (dibaca layar Pengaturan 37).
const kReminderEnabledKey = 'reminder.enabled';
const kReminderTimeKey = 'reminder.time';

/// Izin notifikasi (28): maskot di tengah dengan lencana lonceng, contoh
/// pengingat, dan tiga jam sejajar. Menyimpan pilihan dan jam pengingat.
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
      onBack: () => context.goBack(Routes.dailyGoal),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: MiroSpace.x2),
          const Center(child: _BellMascot()),
          const SizedBox(height: MiroSpace.x3),
          Semantics(
            header: true,
            child: Text(
              context.tr('notif.title'),
              textAlign: TextAlign.center,
              style: MiroText.pageTitle,
            ),
          ),
          const SizedBox(height: MiroSpace.x2),
          Text(
            context.tr('notif.body'),
            textAlign: TextAlign.center,
            style: MiroText.body.copyWith(color: MiroColors.ink2),
          ),
          const SizedBox(height: MiroSpace.x4),
          _PreviewCard(
            text: context.tr(
              'notif.previewText',
              args: {'name': name.isEmpty ? '' : name},
            ),
          ),
          const SizedBox(height: MiroSpace.x4),
          Text(context.tr('notif.time'), style: MiroText.cardTitle),
          const SizedBox(height: MiroSpace.x2),
          Row(
            children: [
              for (var i = 0; i < kReminderTimes.length; i++) ...[
                if (i > 0) const SizedBox(width: MiroSpace.x2),
                Expanded(
                  child: _TimeTile(
                    time: kReminderTimes[i].$1,
                    label: context.tr('notif.${kReminderTimes[i].$2}'),
                    selected: _time == i,
                    onTap: () => setState(() => _time = i),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: MiroSpace.x3),
        ],
      ),
      footer: MiroStickyFooter(
        primary: MiroButton(
          label: context.tr('notif.allow'),
          onPressed: () => _finish(allow: true),
        ),
        secondary: MiroTextLink(
          label: context.tr('common.later'),
          tone: MiroTextLinkTone.ink,
          onPressed: () => _finish(allow: false),
        ),
      ),
    );
  }
}

class _BellMascot extends StatelessWidget {
  const _BellMascot();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 170,
      height: 150,
      child: Stack(
        children: [
          const Align(
            alignment: Alignment.bottomCenter,
            child: MascotImage(pose: MascotPose.main, height: 150, width: 120),
          ),
          Positioned(
            right: 0,
            top: 12,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: MiroColors.amber500,
                borderRadius: BorderRadius.circular(MiroRadius.lg),
              ),
              child: Icon(
                PhosphorIcons.bell(PhosphorIconsStyle.bold),
                color: MiroColors.navy900,
                size: 26,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(MiroSpace.x3),
      decoration: BoxDecoration(
        color: MiroColors.surface,
        borderRadius: BorderRadius.circular(MiroRadius.lg),
        border: Border.all(color: MiroColors.line, width: 2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(MiroRadius.sm),
            child: Image.asset(
              'assets/brand/miro-logo-512.png',
              width: 36,
              height: 36,
              excludeFromSemantics: true,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        kAppName,
                        style: MiroText.label
                            .copyWith(fontWeight: FontWeight.w900),
                      ),
                    ),
                    Text(
                      context.tr('notif.preview'),
                      style: MiroText.small.copyWith(color: MiroColors.ink3),
                    ),
                  ],
                ),
                Text(
                  text,
                  style: MiroText.label.copyWith(
                    color: MiroColors.ink2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeTile extends StatelessWidget {
  const _TimeTile({
    required this.time,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String time;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? MiroColors.white : MiroColors.ink;
    return MiroPressable(
      onTap: onTap,
      selected: selected,
      semanticsLabel: '$time, $label',
      excludeChildSemantics: true,
      color: selected ? MiroColors.navy900 : MiroColors.surface,
      lipColor: selected ? MiroColors.navy950 : MiroColors.line,
      lip: MiroLip.card,
      border: Border.all(
        color: selected ? MiroColors.navy900 : MiroColors.line,
        width: 2,
      ),
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        children: [
          Text(time, style: MiroText.cardTitle.copyWith(color: fg)),
          Text(label, style: MiroText.small.copyWith(color: fg)),
        ],
      ),
    );
  }
}
