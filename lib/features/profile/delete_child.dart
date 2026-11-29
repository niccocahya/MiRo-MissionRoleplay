import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/sheets/type_confirm_sheet.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_text_link.dart';
import '../badges/badge_providers.dart';

/// Hapus profil anak (HANDOFF 40): ringkasan yang ikut terhapus, unduh data
/// dulu, ketik nama anak. Memakai `ChildDeletionService` lama.
Future<void> deleteChildFlow(
  BuildContext context,
  WidgetRef ref,
  ChildProfile child,
) async {
  ChildAchievements? ach;
  try {
    ach = await ref.read(childAchievementsProvider(child.id).future);
  } catch (_) {
    ach = null; // ringkasan opsional; penghapusan tetap bisa dilanjutkan
  }
  final moments = ref.read(momentsProvider).value ?? const [];
  final photos = moments
      .where((m) => m.childIds.contains(child.id))
      .fold<int>(0, (s, m) => s + m.photoUrls.length);
  if (!context.mounted) return;

  Widget stat(int n, String label) => Expanded(
        child: Column(
          children: [
            Text('$n', style: MiroText.h2),
            Text(label, style: MiroText.label.copyWith(color: MiroColors.ink2)),
          ],
        ),
      );

  final ok = await showTypeConfirmSheet(
    context,
    title: context.tr('deleteChild.title', args: {'name': child.name}),
    body: context.tr('deleteChild.body'),
    word: child.name.toUpperCase(),
    confirmLabel: context.tr('deleteChild.confirm'),
    extra: Column(
      children: [
        Row(
          children: [
            stat(ach?.logs.length ?? 0, context.tr('deleteChild.missions')),
            stat(ach?.collected ?? 0, context.tr('deleteChild.badges')),
            stat(photos, context.tr('deleteChild.photos')),
          ],
        ),
        const SizedBox(height: MiroSpace.x2),
        MiroTextLink(
          label: context.tr('deleteChild.download', args: {'name': child.name}),
          tone: MiroTextLinkTone.sky,
          onPressed: () => ref.read(accountActionsProvider).exportData(),
        ),
      ],
    ),
  );
  if (!ok || !context.mounted) return;
  try {
    await ref.read(accountActionsProvider).deleteChild(child);
  } on AppException {
    if (context.mounted) showMiroToast(context, context.tr('common.failed'));
    return;
  }
  ref.invalidate(childrenProvider);
  ref.invalidate(momentsProvider);
  if (!context.mounted) return;
  showMiroToast(
    context,
    context.tr('deleteChild.done', args: {'name': child.name}),
  );
  context.go(Routes.profile);
}
