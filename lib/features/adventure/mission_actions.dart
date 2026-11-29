import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/game/mission_path.dart';
import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/router/routes.dart';
import '../../core/services/favorite_missions_service.dart';
import '../../data/models/models.dart';
import '../../shared/sheets/mission_detail_sheet.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_sheet.dart';
import '../mission/mission_run_controller.dart';
import 'adventure_providers.dart';
import 'labels.dart';

/// Misi favorit (B10). Membungkus layanan lama (disimpan di perangkat per
/// anak) supaya tes bisa menimpanya tanpa Supabase.
final favoriteMissionIdsProvider =
    Provider<Set<String>>((ref) => ref.watch(favoriteMissionsProvider));

final toggleFavoriteProvider = Provider<void Function(String missionId)>(
  (ref) => (id) => ref.read(favoriteMissionsProvider.notifier).toggle(id),
);

/// Mulai misi: Pilih peserta (03) jika ada ≥ 2 anak, selain itu langsung
/// Mainkan (HANDOFF 2, PRD F5). Memakai `go`: Beranda tidak ditahan di
/// bawah alur misi, jadi datanya dimuat ulang segar setelah misi tersimpan.
Future<void> startMission(
  BuildContext context,
  WidgetRef ref,
  MissionData mission,
) async {
  final account = await ref.read(accountProvider.future);
  if (account?.isTeacher ?? false) {
    if (!context.mounted) return;
    final klass = await ref.read(activeClassProvider.future);
    if (!context.mounted) return;
    if (klass == null) {
      showMiroToast(context, context.tr('class.serverWait'));
      return;
    }
    context.go(Routes.classStart(mission.id), extra: mission);
    return;
  }
  final kids = await ref.read(childrenProvider.future);
  if (!context.mounted || kids.isEmpty) return;
  if (kids.length >= 2) {
    context.go(Routes.participants(mission.id), extra: mission);
    return;
  }
  ref.read(missionRunProvider.notifier).start(mission, [kids.first.id]);
  context.go(Routes.play(mission.id));
}

/// "1 sampai 2" untuk deret berurutan, "3 dan 4" / "3, 4, dan 5" lainnya.
String numberList(BuildContext context, List<int> n, {bool range = false}) {
  if (range && n.length >= 2 && n.last - n.first == n.length - 1) {
    final to = context.tr('common.and') == 'dan' ? 'sampai' : 'to';
    return '${n.first} $to ${n.last}';
  }
  return context.joinNames([for (final x in n) '$x']);
}

/// Buka sheet detail misi (18) atau Misi Puncak (47) untuk satu baris
/// timeline.
Future<void> openMissionDetail(
  BuildContext context,
  WidgetRef ref, {
  required MissionRow row,
  required RoleTimeline timeline,
}) {
  final m = row.mission;
  final lang = MiroLocaleScope.langOf(context);
  final role = roleColor(m.roleId);
  final roleName = context.roleFull(m.roleId);
  final done =
      row.state == MissionRowState.done || row.state == MissionRowState.perfect;

  final regular = [
    for (final r in timeline.rows)
      if (!r.mission.isCapstone) r,
  ];
  bool isDone(MissionRow r) =>
      r.state == MissionRowState.done || r.state == MissionRowState.perfect;
  final doneNums = [
    for (final r in regular)
      if (isDone(r)) r.number,
  ];
  final leftNums = [
    for (final r in regular)
      if (!isDone(r)) r.number,
  ];

  final ages = m.ageMin == null
      ? null
      : m.ageMax == null
          ? context.tr('detail.agesFrom', args: {'min': m.ageMin})
          : context.tr(
              'detail.ages',
              args: {'min': m.ageMin, 'max': m.ageMax},
            );

  final data = MissionDetailData(
    mission: m,
    role: role,
    pill: m.isCapstone
        ? context.tr('capstone.pill')
        : context.tr('detail.pill', args: {'role': roleName, 'n': row.number}),
    chips: [
      context.tr('home.minutes', args: {'n': m.durationMinutes}),
      if (ages != null) ages,
      if (m.isCapstone) context.tr('capstone.allKids'),
      for (final e in m.skillsReward.entries)
        m.isCapstone
            ? context.skillLabel(e.key)
            : context.tr(
                'detail.skill',
                args: {'skill': context.skillLabel(e.key), 'n': e.value},
              ),
    ],
    startLabel: m.isCapstone && leftNums.isNotEmpty && !done
        ? context.tr('capstone.locked', args: {'n': leftNums.length})
        : done
            ? context.tr('detail.replay')
            : context.tr('home.start'),
    canStart: row.state != MissionRowState.locked ||
        (m.isCapstone && leftNums.isEmpty),
    requirements: m.isCapstone
        ? [
            if (doneNums.isNotEmpty)
              (
                context.tr(
                  'capstone.missionsDone',
                  args: {'list': numberList(context, doneNums, range: true)},
                ),
                true,
              ),
            if (leftNums.isNotEmpty)
              (
                context.tr(
                  'capstone.missionsLeft',
                  args: {
                    'list': numberList(context, leftNums),
                    'n': leftNums.length,
                  },
                ),
                false,
              ),
          ]
        : const [],
    rewardTitle: context.tr('capstone.certificate', args: {'role': roleName}),
    skillChipFrom: 1 + (ages == null ? 0 : 1) + (m.isCapstone ? 1 : 0),
  );

  return showMiroSheet<void>(
    context,
    child: Consumer(
      builder: (sheetContext, sheetRef, _) {
        final fav = sheetRef.watch(favoriteMissionIdsProvider).contains(m.id);
        return MissionDetailSheet(
          data: data,
          lang: lang,
          isFavorite: fav,
          onToggleFavorite: () {
            sheetRef.read(toggleFavoriteProvider)(m.id);
            if (!fav) {
              showMiroToast(
                sheetContext,
                sheetContext.tr('detail.favoriteAdded'),
              );
            }
          },
          // Sheet sudah ditutup saat ini dipanggil: pakai context halaman.
          onStart: () {
            if (context.mounted) startMission(context, ref, m);
          },
        );
      },
    ),
  );
}
