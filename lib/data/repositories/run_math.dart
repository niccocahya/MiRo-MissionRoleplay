import '../../core/game/badges.dart';
import '../../core/game/mission_run.dart';
import '../../core/game/streak.dart';
import '../../core/utils/miro_date.dart';
import '../models/models.dart';
import 'repositories.dart';

/// Perhitungan hasil sesi yang dipakai bersama oleh repository Supabase dan
/// Fake, supaya keduanya (dan RPC SQL) memberi angka yang sama. Murni.
MissionRunResult computeRunResult({
  required MissionRunInput input,
  required Account account,
  required List<ChildProfile> children,
  required Map<String, Set<String>> completedByChild,
  required List<StreakActivity> activitiesBefore,
  required Set<DateTime> frozenDays,
  Map<String, String> missionRoles = const {},
}) {
  final today = MiroDate.dayOf(input.completedAt);
  final byId = {for (final c in children) c.id: c};

  // Anak yang sudah main hari ini (tidak dapat bonus misi pertama).
  final playedToday = <String>{
    for (final a in activitiesBefore)
      if (MiroDate.dayOf(a.completedAt) == today) ...a.childIds,
  };

  final participants = applyMissionRun(
    mission: RunMission(
      xpReward: input.mission.xpReward,
      isCapstone: input.mission.isCapstone,
      skillsReward: input.mission.skillsReward,
    ),
    hasPhoto: input.photoCount > 0,
    hasReflection: input.hasReflection,
    participants: [
      for (final id in input.childIds)
        ParticipantBefore(
          childId: id,
          totalXp: byId[id]?.totalXp ?? 0,
          alreadyCompleted:
              completedByChild[id]?.contains(input.mission.id) ?? false,
          playedToday: playedToday.contains(id),
        ),
    ],
  );

  final before = computeStreak(
    minutesByDay: minutesByDay(activitiesBefore),
    goal: account.dailyGoalMinutes,
    today: today,
    frozenDays: frozenDays,
  );
  final after = computeStreak(
    minutesByDay: minutesByDay([
      ...activitiesBefore,
      ChildStreakActivity(
        sessionKey: input.runId,
        completedAt: input.completedAt,
        minutes: input.mission.durationMinutes,
        roleId: input.mission.roleId,
        childIds: input.childIds,
      ),
    ]),
    goal: account.dailyGoalMinutes,
    today: today,
    frozenDays: frozenDays,
  );

  // Lencana: misi selesai per peran sebelum dan sesudah sesi ini.
  final badges = <String, List<BadgeAward>>{};
  for (final p in participants) {
    final perRole = <String, int>{};
    for (final id in completedByChild[p.childId] ?? const <String>{}) {
      final role = missionRoles[id];
      if (role != null) perRole[role] = (perRole[role] ?? 0) + 1;
    }
    final afterRole = {...perRole};
    if (!p.isReplay) {
      afterRole[input.mission.roleId] =
          (afterRole[input.mission.roleId] ?? 0) + 1;
    }
    final won = badgesForRun(
      countsBefore:
          badgeCounts(completedPerRole: perRole, streak: before.count),
      countsAfter:
          badgeCounts(completedPerRole: afterRole, streak: after.count),
    );
    if (won.isNotEmpty) badges[p.childId] = won;
  }

  return MissionRunResult(
    participants: participants,
    streakBefore: before,
    streakAfter: after,
    badges: badges,
  );
}

/// [StreakActivity] yang juga tahu anak peserta (untuk bonus misi pertama).
class ChildStreakActivity extends StreakActivity {
  const ChildStreakActivity({
    required super.sessionKey,
    required super.completedAt,
    required super.minutes,
    super.roleId,
    this.childIds = const [],
  });

  final List<String> childIds;
}

extension on StreakActivity {
  List<String> get childIds => this is ChildStreakActivity
      ? (this as ChildStreakActivity).childIds
      : const [];
}
