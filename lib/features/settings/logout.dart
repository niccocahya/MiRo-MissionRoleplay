import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/l10n/tr.dart';
import '../../core/providers/child_provider.dart';
import '../../core/providers/data_providers.dart';
import '../../core/router/routes.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_sheet.dart';
import '../mission/mission_run_controller.dart';

/// Keluar dari akun dengan konfirmasi (37). Sama dengan layar lama: keluar
/// Supabase lalu anak terpilih dihapus; tambahan v2: profil aktif dan draf
/// misi milik akun ini ikut dibersihkan, lalu kembali ke Splash.
Future<void> confirmLogout(BuildContext context, WidgetRef ref) async {
  final ok = await showMiroSheet<bool>(
    context,
    child: MiroAlertSheet(
      title: context.tr('settings.logoutTitle'),
      body: context.tr('settings.logoutBody'),
      safeLabel: context.tr('common.cancel'),
      dangerLabel: context.tr('settings.logoutConfirm'),
      safeVariant: MiroButtonVariant.secondary,
      onSafe: () => Navigator.of(context).pop(false),
      onDanger: () => Navigator.of(context).pop(true),
    ),
  );
  if (ok != true || !context.mounted) return;
  try {
    await ref.read(accountActionsProvider).signOut();
  } on AppException {
    if (context.mounted) showMiroToast(context, context.tr('common.failed'));
    return;
  }
  await ref.read(selectedChildIdProvider.notifier).clear();
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove('active_profile');
  await MissionRunController.clearSaved();
  ref.invalidate(accountProvider);
  ref.invalidate(childrenProvider);
  if (context.mounted) context.go(Routes.splash);
}
