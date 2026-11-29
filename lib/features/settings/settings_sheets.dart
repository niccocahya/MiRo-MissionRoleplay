import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/providers/language_provider.dart';
import '../../core/providers/notification_prefs_provider.dart';
import '../../core/theme/miro_tokens.dart';
import '../../shared/widgets/miro_controls.dart';
import '../../shared/widgets/miro_sheet.dart';
import '../../shared/widgets/radio_card.dart';
import '../setup/notifications_permission_page.dart';

/// Pengingat harian (disimpan di perangkat, sama dengan layar 28).
class ReminderPrefs {
  const ReminderPrefs({required this.enabled, required this.time});

  final bool enabled;
  final String time;
}

class ReminderNotifier extends AsyncNotifier<ReminderPrefs> {
  @override
  Future<ReminderPrefs> build() async {
    final p = await SharedPreferences.getInstance();
    return ReminderPrefs(
      enabled: p.getBool(kReminderEnabledKey) ?? false,
      time: p.getString(kReminderTimeKey) ?? kReminderTimes.first.$1,
    );
  }

  Future<void> set({bool? enabled, String? time}) async {
    final cur = state.value ??
        ReminderPrefs(enabled: false, time: kReminderTimes.first.$1);
    final next = ReminderPrefs(
      enabled: enabled ?? cur.enabled,
      time: time ?? cur.time,
    );
    state = AsyncData(next);
    final p = await SharedPreferences.getInstance();
    await p.setBool(kReminderEnabledKey, next.enabled);
    await p.setString(kReminderTimeKey, next.time);
  }
}

final reminderProvider = AsyncNotifierProvider<ReminderNotifier, ReminderPrefs>(
  ReminderNotifier.new,
);

/// Pilih target harian (17 di Pengaturan).
Future<void> showGoalSheet(BuildContext context, WidgetRef ref, int current) =>
    showMiroSheet<void>(
      context,
      child: MiroSheet(
        title: context.tr('settings.goalTitle'),
        child: Column(
          children: [
            for (final m in const [10, 15, 30, 45]) ...[
              RadioCard(
                title: context.tr('settings.minutes', args: {'n': m}),
                selected: m == current,
                onTap: () async {
                  Navigator.of(context).pop();
                  await ref.read(accountRepositoryProvider).setDailyGoal(m);
                  ref.invalidate(accountProvider);
                },
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );

/// Pilih jam pengingat.
Future<void> showReminderTimeSheet(
  BuildContext context,
  WidgetRef ref,
  String current,
) =>
    showMiroSheet<void>(
      context,
      child: MiroSheet(
        title: context.tr('settings.reminderTime'),
        child: Column(
          children: [
            for (final (t, _) in kReminderTimes) ...[
              RadioCard(
                title: t,
                selected: t == current,
                onTap: () {
                  Navigator.of(context).pop();
                  ref.read(reminderProvider.notifier).set(time: t);
                },
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );

/// Pilih bahasa (23 di Pengaturan).
Future<void> showLanguageSheet(BuildContext context, WidgetRef ref) =>
    showMiroSheet<void>(
      context,
      child: Consumer(
        builder: (context, ref, _) {
          final lang = ref.watch(languageProvider);
          return MiroSheet(
            title: context.tr('settings.language'),
            child: Column(
              children: [
                for (final (code, key) in const [
                  ('id', 'settings.langId'),
                  ('en', 'settings.langEn'),
                ]) ...[
                  RadioCard(
                    title: context.tr(key),
                    selected: lang == code,
                    onTap: () {
                      ref.read(languageProvider.notifier).setLanguage(code);
                      Navigator.of(context).pop();
                    },
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          );
        },
      ),
    );

/// Jenis notifikasi (fitur lama: filter kategori).
Future<void> showNotificationTypesSheet(BuildContext context) =>
    showMiroSheet<void>(
      context,
      child: Consumer(
        builder: (context, ref, _) {
          final muted = ref.watch(notificationPrefsProvider);
          final lang = MiroLocaleScope.langOf(context);
          return MiroSheet(
            title: context.tr('settings.notifTypes'),
            child: Column(
              children: [
                for (final c in kNotificationCategories)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(c.label(lang), style: MiroText.title),
                        ),
                        MiroSwitch(
                          value: !muted.contains(c.id),
                          label: c.label(lang),
                          onChanged: (v) => ref
                              .read(notificationPrefsProvider.notifier)
                              .toggle(c.id, v),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );

/// Baris pengaturan dengan segmented control (ukuran teks, kecepatan suara).
class SettingsSegmentRow<T> extends StatelessWidget {
  const SettingsSegmentRow({
    super.key,
    required this.title,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String title;
  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: MiroText.title),
          const SizedBox(height: MiroSpace.x2),
          MiroSegmented<T>(
            options: options,
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
