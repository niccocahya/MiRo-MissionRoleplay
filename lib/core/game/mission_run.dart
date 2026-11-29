import 'level.dart';
import 'xp.dart';

/// Hasil satu sesi misi untuk setiap anak peserta (PRD F5, F8). Murni.
///
/// RPC `complete_mission_run` (supabase/migrations) harus memberi hasil
/// yang identik untuk masukan yang sama (DECISIONS §D.4).

/// Keadaan satu anak sebelum sesi.
class ParticipantBefore {
  const ParticipantBefore({
    required this.childId,
    required this.totalXp,
    required this.alreadyCompleted,
    required this.playedToday,
  });

  final String childId;

  /// `children.total_xp` (H6).
  final int totalXp;

  /// Anak ini sudah pernah menyelesaikan misi ini (= replay, tanpa XP).
  final bool alreadyCompleted;

  /// Anak ini sudah menyelesaikan misi lain hari ini (tanpa bonus misi
  /// pertama hari itu).
  final bool playedToday;
}

/// Data misi untuk perhitungan.
class RunMission {
  const RunMission({
    required this.xpReward,
    required this.isCapstone,
    required this.skillsReward,
  });

  /// `missions_master.xp_reward`.
  final int? xpReward;
  final bool isCapstone;

  /// `missions_master.skills_reward` (kunci skill → poin).
  final Map<String, int> skillsReward;
}

/// Hasil untuk satu anak.
class ParticipantResult {
  const ParticipantResult({
    required this.childId,
    required this.xp,
    required this.totalXpBefore,
    required this.skillGains,
    required this.isReplay,
  });

  final String childId;
  final XpBreakdown xp;
  final int totalXpBefore;

  /// Poin skill yang ditambahkan (kosong jika replay).
  final Map<String, int> skillGains;
  final bool isReplay;

  int get totalXpAfter => totalXpBefore + xp.total;
  LevelInfo get levelBefore => levelFromXp(totalXpBefore);
  LevelInfo get levelAfter => levelFromXp(totalXpAfter);
  bool get leveledUp => levelAfter.level > levelBefore.level;
}

/// Hitung hasil sesi untuk setiap peserta. XP dan poin skill **tidak
/// dibagi**: setiap anak menerima jumlah penuh. Anak yang mengulang misi
/// tidak mendapat XP maupun poin skill (aturan lama `replayed`).
List<ParticipantResult> applyMissionRun({
  required RunMission mission,
  required List<ParticipantBefore> participants,
  required bool hasPhoto,
  required bool hasReflection,
}) {
  return [
    for (final p in participants)
      ParticipantResult(
        childId: p.childId,
        totalXpBefore: p.totalXp < 0 ? 0 : p.totalXp,
        isReplay: p.alreadyCompleted,
        xp: xpForRun(
          missionXp: mission.xpReward,
          isCapstone: mission.isCapstone,
          hasPhoto: hasPhoto,
          hasReflection: hasReflection,
          isFirstOfDay: !p.playedToday,
          isReplay: p.alreadyCompleted,
        ),
        skillGains: p.alreadyCompleted
            ? const {}
            : {
                for (final e in mission.skillsReward.entries)
                  if (e.value > 0) e.key: e.value,
              },
      ),
  ];
}
