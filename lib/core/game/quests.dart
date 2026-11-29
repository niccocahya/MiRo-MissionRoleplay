/// Tantangan harian dan Peti (PRD F10). Fungsi murni.
library;

import 'dart:math';

/// Jenis tantangan harian.
enum QuestKind {
  /// Selesaikan N misi.
  completeMissions,

  /// Tambahkan N foto momen.
  addPhotos,

  /// Coba peran yang belum dimainkan minggu ini.
  newRoleThisWeek,

  /// Mainkan misi bersama ≥ 2 anak (orang tua dengan ≥ 2 anak).
  playTogether,

  /// Jalankan misi kerja kelompok (guru).
  groupWork,
}

/// Satu tantangan hari ini.
class Quest {
  const Quest({required this.kind, required this.target, required this.fish});

  final QuestKind kind;
  final int target;

  /// Hadiah Ikan saat selesai.
  final int fish;
}

/// Hitungan aktivitas hari ini, masukan untuk progres tantangan.
class QuestCounters {
  const QuestCounters({
    this.missions = 0,
    this.photos = 0,
    this.newRolesThisWeek = 0,
    this.togetherSessions = 0,
    this.groupSessions = 0,
    this.rolesThisWeek = 0,
  });

  final int missions;
  final int photos;
  final int newRolesThisWeek;
  final int togetherSessions;
  final int groupSessions;

  /// Peran berbeda yang dimainkan minggu ini (tantangan mingguan 10).
  final int rolesThisWeek;
}

/// Tiga tantangan untuk hari ini. Pilihan mengikuti tipe akun:
/// orang tua multi-anak mendapat "main bersama", guru mendapat "kerja
/// kelompok" (PRD F10).
List<Quest> questsForDay({required bool isTeacher, required int childCount}) {
  return [
    const Quest(kind: QuestKind.completeMissions, target: 1, fish: 10),
    const Quest(kind: QuestKind.addPhotos, target: 1, fish: 10),
    if (isTeacher)
      const Quest(kind: QuestKind.groupWork, target: 1, fish: 15)
    else if (childCount >= 2)
      const Quest(kind: QuestKind.playTogether, target: 1, fish: 15)
    else
      const Quest(kind: QuestKind.newRoleThisWeek, target: 1, fish: 15),
  ];
}

/// Progres satu tantangan (dibatasi ke target).
int questProgress(Quest q, QuestCounters c) {
  final raw = switch (q.kind) {
    QuestKind.completeMissions => c.missions,
    QuestKind.addPhotos => c.photos,
    QuestKind.newRoleThisWeek => c.newRolesThisWeek,
    QuestKind.playTogether => c.togetherSessions,
    QuestKind.groupWork => c.groupSessions,
  };
  return raw.clamp(0, q.target);
}

bool questDone(Quest q, QuestCounters c) => questProgress(q, c) >= q.target;

/// Peti harian bisa dibuka jika semua tantangan hari ini selesai.
bool chestUnlocked(List<Quest> quests, QuestCounters c) =>
    quests.isNotEmpty && quests.every((q) => questDone(q, c));

/// Isi peti: 10 sampai 30 Ikan, atau satu Pembeku Streak (peluang 1:5,
/// hanya jika belum penuh). [seed] dari tanggal + akun agar hasil sama
/// walau peti dibuka ulang (tidak bisa "diulang" untuk hadiah lebih baik).
class ChestReward {
  const ChestReward({this.fish = 0, this.freeze = false});

  final int fish;
  final bool freeze;
}

ChestReward openChest({required int seed, required bool canReceiveFreeze}) {
  final r = Random(seed);
  if (canReceiveFreeze && r.nextInt(5) == 0) {
    return const ChestReward(freeze: true);
  }
  return ChestReward(fish: 10 + r.nextInt(21));
}

/// Satu baris `mission_logs` yang relevan untuk tantangan.
class QuestLog {
  const QuestLog({
    required this.sessionKey,
    required this.roleId,
    required this.childId,
    required this.completedAt,
  });

  /// Run id, atau misi + menit selesai untuk data lama.
  final String sessionKey;
  final String roleId;
  final String childId;
  final DateTime completedAt;
}

/// Hitungan tantangan hari [today] (hari Jakarta dari [dayOf]).
/// Sesi dihitung sekali walau tercatat per anak.
QuestCounters countQuests({
  required List<QuestLog> logs,
  required DateTime today,
  required DateTime Function(DateTime) dayOf,
  required DateTime weekStart,
  int photos = 0,
}) {
  final todaySessions = <String, Set<String>>{};
  final firstByRole = <String, DateTime>{};
  final weekRoles = <String>{};
  for (final l in logs) {
    final day = dayOf(l.completedAt);
    if (day == today) {
      todaySessions.putIfAbsent(l.sessionKey, () => {}).add(l.childId);
    }
    if (!day.isBefore(weekStart)) weekRoles.add(l.roleId);
    final prev = firstByRole[l.roleId];
    if (prev == null || day.isBefore(prev)) firstByRole[l.roleId] = day;
  }
  return QuestCounters(
    missions: todaySessions.length,
    photos: photos,
    togetherSessions: todaySessions.values.where((c) => c.length >= 2).length,
    newRolesThisWeek:
        firstByRole.values.where((d) => !d.isBefore(weekStart)).length,
    rolesThisWeek: weekRoles.length,
  );
}
