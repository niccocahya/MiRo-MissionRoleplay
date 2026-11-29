import 'streak.dart';

/// Ringkasan main bersama (Profil 06). Fungsi murni.
class PlaySummary {
  const PlaySummary({
    required this.monthMinutes,
    required this.sessions,
    required this.weekMinutes,
    required this.bestDay,
    required this.topRole,
  });

  /// Menit main bulan ini (semua anak, tiap sesi sekali).
  final int monthMinutes;

  /// Jumlah sesi misi selesai sepanjang waktu.
  final int sessions;

  /// Menit per hari Senin sampai Minggu minggu ini.
  final List<int> weekMinutes;

  /// Indeks hari (0 = Senin) dengan menit terbanyak minggu ini, atau `null`.
  final int? bestDay;

  /// Peran paling sering dimainkan minggu ini, atau `null`.
  final String? topRole;

  int get weekTotal => weekMinutes.fold(0, (a, b) => a + b);
}

/// [dayOf] mengubah waktu ke hari Jakarta; [weekStart] = Senin minggu ini.
PlaySummary playSummary({
  required List<StreakActivity> activities,
  required DateTime today,
  required DateTime weekStart,
  required DateTime Function(DateTime) dayOf,
}) {
  final seen = <String>{};
  final week = List<int>.filled(7, 0);
  final roles = <String, int>{};
  var month = 0;
  for (final a in activities) {
    if (!seen.add(a.sessionKey)) continue;
    final d = dayOf(a.completedAt);
    if (d.year == today.year && d.month == today.month) month += a.minutes;
    final i = d.difference(weekStart).inDays;
    if (i >= 0 && i < 7) {
      week[i] += a.minutes;
      if (a.roleId.isNotEmpty) roles[a.roleId] = (roles[a.roleId] ?? 0) + 1;
    }
  }
  int? best;
  for (var i = 0; i < 7; i++) {
    if (week[i] > 0 && (best == null || week[i] > week[best])) best = i;
  }
  final top = (roles.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value)))
      .firstOrNull
      ?.key;
  return PlaySummary(
    monthMinutes: month,
    sessions: seen.length,
    weekMinutes: week,
    bestDay: best,
    topRole: top,
  );
}
