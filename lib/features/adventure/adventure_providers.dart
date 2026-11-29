import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/game/mission_path.dart';
import '../../core/game/recommend.dart';
import '../../core/game/streak.dart';
import '../../core/providers/data_providers.dart';
import '../../core/providers/notification_provider.dart';
import '../../core/utils/miro_date.dart';
import '../../data/models/models.dart';

/// Urutan peran baku (mockup 02): Dokter, Koki, Seniman, Guru, Atlet.
const kRoleOrder = ['doctor', 'chef', 'artist', 'teacher', 'athlete'];

/// Peran untuk tab Beranda: urutan baku, peran kesukaan anak aktif dulu
/// (HANDOFF 24).
final rolesProvider = FutureProvider<List<RoleData>>((ref) async {
  final roles = await ref.watch(missionRepositoryProvider).roles();
  final kids = await ref.watch(activeChildrenProvider.future);
  int rank(RoleData r) {
    final i = kRoleOrder.indexOf(r.id);
    return i < 0 ? kRoleOrder.length : i;
  }

  final sorted = [...roles]..sort((a, b) => rank(a).compareTo(rank(b)));
  final interests = <String>[
    for (final k in kids)
      for (final i in k.interests)
        if (roleForInterest(i) case final role?) role,
  ];
  final order = orderRoles(
    roleOrder: [for (final r in sorted) r.id],
    interestRoles: interests,
  );
  final byId = {for (final r in sorted) r.id: r};
  return [for (final id in order) byId[id]!];
});

/// Tab peran yang dipilih; `null` = peran pertama.
class SelectedRoleNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String roleId) => state = roleId;
}

final selectedRoleProvider =
    NotifierProvider<SelectedRoleNotifier, String?>(SelectedRoleNotifier.new);

final roleMissionsProvider =
    FutureProvider.family<List<MissionData>, String>((ref, roleId) {
  return ref.watch(missionRepositoryProvider).missionsForRole(roleId);
});

/// Satu baris timeline: misi + statusnya.
class MissionRow {
  const MissionRow({
    required this.mission,
    required this.state,
    required this.number,
    this.doneBy = const [],
  });

  final MissionData mission;
  final MissionRowState state;
  final int number;
  final List<String> doneBy;
}

/// Isi timeline satu peran untuk anak aktif.
class RoleTimeline {
  const RoleTimeline({required this.rows, required this.capstoneLeft});

  final List<MissionRow> rows;

  /// Misi biasa yang belum selesai (syarat Misi Puncak, 47).
  final int capstoneLeft;

  int get doneCount => rows
      .where(
        (r) =>
            r.state == MissionRowState.done ||
            r.state == MissionRowState.perfect,
      )
      .length;

  bool get allDone => rows.isNotEmpty && doneCount == rows.length;
}

final roleTimelineProvider =
    FutureProvider.family<RoleTimeline, String>((ref, roleId) async {
  final missions = await ref.watch(roleMissionsProvider(roleId).future);
  final progress = await ref.watch(missionProgressProvider.future);
  final states = missionStates(
    missionIds: [for (final m in missions) m.id],
    isDone: progress.isDone,
    isPerfect: progress.isPerfect,
  );
  return RoleTimeline(
    rows: [
      for (var i = 0; i < missions.length; i++)
        MissionRow(
          mission: missions[i],
          state: states[i],
          number: i + 1,
          doneBy: progress.doneBy(missions[i].id),
        ),
    ],
    capstoneLeft: capstoneMissionsLeft(
      regularMissionIds: [
        for (final m in missions)
          if (!m.isCapstone) m.id,
      ],
      isDone: progress.isDone,
    ),
  );
});

/// Data kartu streak (02) dan kalender (11).
class StreakView {
  const StreakView({
    required this.state,
    required this.record,
    required this.minutesByDay,
    required this.today,
    required this.freezes,
    this.brokenCount = 0,
    this.todayMissions = 0,
  });

  final StreakState state;
  final int record;
  final Map<DateTime, int> minutesByDay;
  final DateTime today;
  final int freezes;

  /// Panjang streak yang baru putus (layar 45), 0 jika tidak putus.
  final int brokenCount;

  /// Jumlah sesi misi yang selesai hari ini (kartu streak Beranda).
  final int todayMissions;

  DayStatus statusOf(DateTime day) => dayStatus(
        day: day,
        today: today,
        minutesByDay: minutesByDay,
        goal: state.goal,
      );
}

final streakViewProvider = FutureProvider<StreakView>((ref) async {
  final account = await ref.watch(accountProvider.future);
  final acts = await ref.watch(missionRepositoryProvider).streakActivities();
  final today = MiroDate.dayOf(ref.watch(clockProvider)());
  final goal = account?.dailyGoalMinutes ?? 15;
  final byDay = minutesByDay(acts);
  final state = computeStreak(minutesByDay: byDay, goal: goal, today: today);
  final record = longestStreak(minutesByDay: byDay, goal: goal);
  final broken = state.brokenOn;
  return StreakView(
    brokenCount: broken == null
        ? 0
        : computeStreak(
            minutesByDay: byDay,
            goal: goal,
            today: MiroDate.previous(broken),
          ).count,
    state: state,
    record: record < state.count ? state.count : record,
    minutesByDay: byDay,
    today: today,
    freezes: account?.streakFreezes ?? 0,
    todayMissions:
        acts.where((a) => MiroDate.dayOf(a.completedAt) == today).length,
  );
});

/// Muat ulang semua data Beranda (tarik untuk memuat ulang, setelah misi).
void refreshAdventure(WidgetRef ref) {
  ref.invalidate(accountProvider);
  ref.invalidate(childrenProvider);
  ref.invalidate(missionProgressProvider);
  ref.invalidate(streakViewProvider);
}

/// Ada notifikasi belum dibaca (titik coral di top bar 02). Memakai stream
/// notifikasi lama; gagal = tidak ada titik.
final hasUnreadNotificationsProvider = Provider<bool>((ref) {
  try {
    final list = ref.watch(notificationsProvider).value ?? const [];
    return list.any((n) => n['is_read'] != true);
  } catch (_) {
    return false;
  }
});
