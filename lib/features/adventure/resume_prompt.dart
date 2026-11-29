import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/router/routes.dart';
import '../../shared/widgets/mascot/mascot.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_sheet.dart';
import '../mission/mission_run_controller.dart';

/// "Lanjutkan misi {judul}?" saat app dibuka lagi di tengah misi
/// (HANDOFF 4 edge case). Draf yang misinya tidak ada lagi dibuang.
Future<void> offerResume(BuildContext context, WidgetRef ref) async {
  if (ref.read(missionRunProvider) != null) return;
  final saved = await MissionRunController.loadSaved();
  if (saved == null || !context.mounted) return;

  final kids = await ref.read(childrenProvider.future);
  final known = {for (final k in kids) k.id};
  final missions =
      await ref.read(missionRepositoryProvider).missionsForRole(saved.roleId);
  final mission = missions.where((m) => m.id == saved.missionId).firstOrNull;
  if (mission == null || !saved.childIds.every(known.contains)) {
    await MissionRunController.clearSaved();
    return;
  }
  if (!context.mounted) return;

  final lang = MiroLocaleScope.langOf(context);
  final total = mission.steps(lang).length;
  final resume = await showMiroSheet<bool>(
    context,
    child: MiroAlertSheet(
      title: context.tr('resume.title', args: {'title': mission.title(lang)}),
      body: total == 0
          ? null
          : context.tr(
              'resume.body',
              args: {'n': saved.step + 1, 'total': total},
            ),
      illustration: const MascotImage(pose: MascotPose.main, height: 110),
      safeLabel: context.tr('resume.yes'),
      dangerLabel: context.tr('resume.no'),
      safeVariant: MiroButtonVariant.primary,
      onSafe: () => Navigator.of(context).pop(true),
      onDanger: () => Navigator.of(context).pop(false),
    ),
  );
  if (resume == true) {
    ref.read(missionRunProvider.notifier).resume(saved, mission);
    if (context.mounted) context.go(Routes.play(mission.id));
  } else if (resume == false) {
    await MissionRunController.clearSaved();
  }
}
