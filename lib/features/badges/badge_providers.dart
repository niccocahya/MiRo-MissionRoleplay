import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/game/badges.dart';
import '../../core/providers/data_providers.dart';
import '../../data/models/models.dart';
import '../adventure/adventure_providers.dart';

/// Sertifikat peran yang sudah diraih (32).
class CertificateInfo {
  const CertificateInfo({
    required this.roleId,
    required this.missions,
    this.earnedAt,
    this.peakTitleId,
    this.peakTitleEn,
    this.legacy = false,
  });

  final String roleId;
  final int missions;
  final DateTime? earnedAt;
  final String? peakTitleId;
  final String? peakTitleEn;

  /// Diraih dengan aturan lama (lencana prasyarat), bukan Misi Puncak.
  final bool legacy;
}

/// Lencana bertingkat, progres peran, dan sertifikat satu anak (20, 22, 32).
class ChildAchievements {
  const ChildAchievements({
    required this.counts,
    required this.donePerRole,
    required this.totalPerRole,
    required this.certificates,
    required this.logs,
  });

  /// Hitungan per id lencana (lihat [badgeCounts]).
  final Map<String, int> counts;
  final Map<String, int> donePerRole;
  final Map<String, int> totalPerRole;
  final List<CertificateInfo> certificates;
  final List<MissionLog> logs;

  BadgeTier tierOf(BadgeDef d) => d.tierFor(counts[d.id] ?? 0);

  /// Poin koleksi: Perunggu 1, Perak 2, Emas 3.
  int get collected => kTieredBadges.fold(0, (s, d) => s + tierOf(d).index);
  int get collectable => kTieredBadges.length * 3;

  /// Peran belum bersertifikat dengan progres terbanyak (kartu 22).
  String? get nextCertificateRole {
    final have = {for (final c in certificates) c.roleId};
    final open = [
      for (final r in totalPerRole.keys)
        if (!have.contains(r)) r,
    ]..sort(
        (a, b) => (donePerRole[b] ?? 0).compareTo(donePerRole[a] ?? 0),
      );
    return open.firstOrNull;
  }
}

final childAchievementsProvider =
    FutureProvider.family<ChildAchievements, String>((ref, childId) async {
  final progressRepo = ref.watch(progressRepositoryProvider);
  final roles = await ref.watch(rolesProvider.future);
  final logs = await progressRepo.logs(childId);
  final legacy = await progressRepo.legacyCertificateRoles(childId);
  final moments = await ref.watch(momentsProvider.future);
  final streak = await ref.watch(streakViewProvider.future);

  final done = {for (final l in logs) l.missionId};
  final donePerRole = <String, int>{};
  final totalPerRole = <String, int>{};
  final certs = <CertificateInfo>[];
  for (final r in roles) {
    final missions = await ref.watch(roleMissionsProvider(r.id).future);
    final n = missions.where((m) => done.contains(m.id)).length;
    donePerRole[r.id] = n;
    totalPerRole[r.id] = missions.length;
    final all = missions.isNotEmpty && n == missions.length;
    if (all || legacy.contains(r.id)) {
      final peak = missions.where((m) => m.isCapstone).firstOrNull;
      final dates = [
        for (final l in logs)
          if (l.roleId == r.id && l.completedAt != null) l.completedAt!,
      ]..sort();
      certs.add(
        CertificateInfo(
          roleId: r.id,
          missions: n,
          earnedAt: dates.lastOrNull,
          peakTitleId: peak?.titleId,
          peakTitleEn: peak?.titleEn,
          legacy: !all,
        ),
      );
    }
  }

  return ChildAchievements(
    counts: {
      ...badgeCounts(completedPerRole: donePerRole, streak: streak.record),
      'moment_keeper':
          moments.where((m) => m.childIds.contains(childId)).length,
    },
    donePerRole: donePerRole,
    totalPerRole: totalPerRole,
    certificates: certs,
    logs: logs,
  );
});
