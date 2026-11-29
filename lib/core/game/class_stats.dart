/// Statistik kelas anonim (PRD §7, SECURITY_PRIVACY §1.2). Fungsi murni.
///
/// Hanya agregat per kelas; tidak ada data siswa individual. Statistik
/// tersembunyi sampai kelas punya minimal [kMinClassSessions] sesi, supaya
/// angka tidak bisa menunjuk satu anak (layar 53).
library;

const kMinClassSessions = 3;

bool classStatsVisible(int completedSessions) =>
    completedSessions >= kMinClassSessions;

/// Satu sesi misi kelas (masukan agregat).
class ClassSession {
  const ClassSession({
    required this.roleId,
    required this.minutes,
    required this.attendees,
    this.skillPoints = const {},
    this.mood,
  });

  final String roleId;
  final int minutes;

  /// Jumlah siswa hadir (stepper 13), bukan nama.
  final int attendees;
  final Map<String, int> skillPoints;

  /// Antusiasme kelas 1..5 dari refleksi guru, jika diisi.
  final int? mood;
}

class ClassStats {
  const ClassStats({
    required this.sessions,
    required this.totalMinutes,
    required this.averageAttendance,
    required this.skillCoverage,
    required this.roleCounts,
    this.averageMood,
  });

  final int sessions;
  final int totalMinutes;
  final double averageAttendance;

  /// "Keahlian yang sudah dilatih" (bukan kemampuan kelas, PRD §7).
  final Map<String, int> skillCoverage;
  final Map<String, int> roleCounts;
  final double? averageMood;

  /// Peran yang belum pernah dimainkan, untuk rekomendasi.
  List<String> unplayedRoles(List<String> allRoles) =>
      allRoles.where((r) => (roleCounts[r] ?? 0) == 0).toList();
}

/// Agregat kelas, atau `null` jika belum cukup sesi (layar 53).
ClassStats? aggregateClassStats(List<ClassSession> sessions) {
  if (!classStatsVisible(sessions.length)) return null;
  final skills = <String, int>{};
  final roles = <String, int>{};
  var minutes = 0;
  var attendance = 0;
  final moods = <int>[];
  for (final s in sessions) {
    minutes += s.minutes;
    attendance += s.attendees;
    roles[s.roleId] = (roles[s.roleId] ?? 0) + 1;
    s.skillPoints.forEach((k, v) => skills[k] = (skills[k] ?? 0) + v);
    if (s.mood != null) moods.add(s.mood!);
  }
  return ClassStats(
    sessions: sessions.length,
    totalMinutes: minutes,
    averageAttendance: attendance / sessions.length,
    skillCoverage: skills,
    roleCounts: roles,
    averageMood:
        moods.isEmpty ? null : moods.reduce((a, b) => a + b) / moods.length,
  );
}
