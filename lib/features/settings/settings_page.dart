import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/app_info.dart';
import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/providers/settings_provider.dart';
import '../../core/providers/text_size_provider.dart';
import '../../core/providers/tts_speed_provider.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_controls.dart';
import '../../shared/widgets/miro_list.dart';
import '../../shared/widgets/miro_text_link.dart';
import 'logout.dart';
import 'settings_sheets.dart';

/// Pengaturan (HANDOFF 37) + fitur lama: ukuran teks (B13), kecepatan
/// suara (B8), jenis notifikasi, lisensi.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final account = ref.watch(accountProvider).value;
    final reminder = ref.watch(reminderProvider).value;
    final lang = MiroLocaleScope.langOf(context);
    final speed = ref.watch(ttsSpeedProvider);
    final size = ref.watch(textSizeProvider);

    Widget toggle(bool v, String label, ValueChanged<bool> onChanged) =>
        MiroSwitch(value: v, label: label, onChanged: onChanged);

    final plan = account == null
        ? ''
        : account.plan == Plan.free
            ? context.tr('settings.planFree')
            : account.planSource == 'legacy'
                ? context.tr('settings.planLegacy')
                : context.tr('settings.planFamily');

    return MiroScaffold(
      header: MiroPageHeader(
        title: context.tr('settings.title'),
        onBack: () => context.pop(),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MiroListGroup(
            title: context.tr('settings.reminders'),
            children: [
              MiroListRow(
                icon: PhosphorIcons.bell(PhosphorIconsStyle.bold),
                tone: MiroListTone.amber,
                title: context.tr('settings.reminder'),
                subtitle: reminder?.enabled ?? false
                    ? context.tr(
                        'settings.reminderAt',
                        args: {'time': reminder!.time},
                      )
                    : context.tr('settings.reminderOff'),
                onTap: reminder?.enabled ?? false
                    ? () => showReminderTimeSheet(context, ref, reminder!.time)
                    : null,
                trailing: toggle(
                  reminder?.enabled ?? false,
                  context.tr('settings.reminder'),
                  (v) => ref.read(reminderProvider.notifier).set(enabled: v),
                ),
              ),
              MiroListRow(
                icon: PhosphorIcons.timer(PhosphorIconsStyle.bold),
                title: context.tr('settings.goal'),
                value: context.tr(
                  'settings.minutes',
                  args: {'n': account?.dailyGoalMinutes ?? 15},
                ),
                onTap: () => showGoalSheet(
                  context,
                  ref,
                  account?.dailyGoalMinutes ?? 15,
                ),
              ),
              MiroListRow(
                icon: PhosphorIcons.bellRinging(PhosphorIconsStyle.bold),
                tone: MiroListTone.coral,
                title: context.tr('settings.notifTypes'),
                onTap: () => showNotificationTypesSheet(context),
              ),
            ],
          ),
          const SizedBox(height: MiroSpace.x5),
          MiroListGroup(
            title: context.tr('settings.soundMotion'),
            children: [
              MiroListRow(
                icon: PhosphorIcons.speakerHigh(PhosphorIconsStyle.bold),
                tone: MiroListTone.green,
                title: context.tr('settings.voice'),
                trailing: toggle(
                  s.voice,
                  context.tr('settings.voice'),
                  (v) => ref.read(settingsProvider.notifier).setVoice(v),
                ),
              ),
              if (s.voice)
                SettingsSegmentRow<TtsSpeed>(
                  title: context.tr('settings.voiceSpeed'),
                  value: speed,
                  options: [
                    (TtsSpeed.slow, context.tr('speed.slow')),
                    (TtsSpeed.normal, context.tr('speed.normal')),
                    (TtsSpeed.fast, context.tr('speed.fast')),
                  ],
                  onChanged: (v) =>
                      ref.read(ttsSpeedProvider.notifier).setSpeed(v),
                ),
              MiroListRow(
                icon: PhosphorIcons.vibrate(PhosphorIconsStyle.bold),
                tone: MiroListTone.coral,
                title: context.tr('settings.haptics'),
                trailing: toggle(
                  s.haptics,
                  context.tr('settings.haptics'),
                  (v) => ref.read(settingsProvider.notifier).setHaptics(v),
                ),
              ),
              MiroListRow(
                icon: PhosphorIcons.waveform(PhosphorIconsStyle.bold),
                tone: MiroListTone.teacher,
                title: context.tr('settings.reduceMotion'),
                subtitle: s.reduceMotion == null
                    ? context.tr('settings.reduceMotionAuto')
                    : context.tr('settings.reduceMotionOn'),
                trailing: toggle(
                  s.reduceMotion ?? false,
                  context.tr('settings.reduceMotion'),
                  // Mati = kembali mengikuti perangkat.
                  (v) => ref
                      .read(settingsProvider.notifier)
                      .setReduceMotion(v ? true : null),
                ),
              ),
            ],
          ),
          const SizedBox(height: MiroSpace.x5),
          MiroListGroup(
            title: context.tr('settings.display'),
            children: [
              SettingsSegmentRow<AppTextSize>(
                title: context.tr('settings.textSize'),
                value: size,
                options: [
                  (AppTextSize.small, context.tr('size.small')),
                  (AppTextSize.medium, context.tr('size.medium')),
                  (AppTextSize.large, context.tr('size.large')),
                ],
                onChanged: (v) =>
                    ref.read(textSizeProvider.notifier).setSize(v),
              ),
            ],
          ),
          const SizedBox(height: MiroSpace.x5),
          MiroListGroup(
            title: context.tr('settings.account'),
            children: [
              MiroListRow(
                icon: PhosphorIcons.globe(PhosphorIconsStyle.bold),
                title: context.tr('settings.language'),
                value: context
                    .tr(lang == 'id' ? 'settings.langId' : 'settings.langEn'),
                onTap: () => showLanguageSheet(context, ref),
              ),
              MiroListRow(
                icon: PhosphorIcons.star(PhosphorIconsStyle.bold),
                tone: MiroListTone.coral,
                title: context.tr('settings.plan'),
                subtitle: plan,
                onTap: () => context.push(Routes.plans),
              ),
              MiroListRow(
                icon: PhosphorIcons.shieldCheck(PhosphorIconsStyle.bold),
                tone: MiroListTone.green,
                title: context.tr('settings.privacy'),
                onTap: () => context.push(Routes.privacy),
              ),
              MiroListRow(
                icon: PhosphorIcons.scroll(PhosphorIconsStyle.bold),
                tone: MiroListTone.navy,
                title: context.tr('settings.licenses'),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'MiRO',
                  applicationVersion: kAppVersion,
                ),
              ),
            ],
          ),
          const SizedBox(height: MiroSpace.x5),
          MiroButton(
            label: context.tr('settings.logout'),
            variant: MiroButtonVariant.dangerOutline,
            icon: PhosphorIcons.signOut(PhosphorIconsStyle.bold),
            onPressed: () => confirmLogout(context, ref),
          ),
          const SizedBox(height: MiroSpace.x3),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                context.tr('settings.version', args: {'v': kAppVersion}),
                style: MiroText.label.copyWith(color: MiroColors.ink2),
              ),
              MiroTextLink(
                label: context.tr('settings.help'),
                tone: MiroTextLinkTone.sky,
                onPressed: () => context.push(Routes.help),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
