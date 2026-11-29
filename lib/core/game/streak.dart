import '../utils/miro_date.dart';

/// Streak dan target harian milik **akun** (PRD F9, DECISIONS B5). Murni.
///
/// Hari tercapai jika total menit misi selesai hari itu ≥ target harian.
/// Menit diambil dari `missions_master.duration_minutes` (H7), dihitung
/// **per sesi** (satu sesi dengan 2 anak = menit misi sekali, bukan dua
/// kali). Hari yang terlewat bisa dilindungi Pembeku Streak: tidak
/// menambah angka, tetapi tidak memutus streak.
abstract final class StreakRules {
  static const freezeCost = 100; // Ikan
  static const maxFreezes = 2;
  static const restoreCost = 200; // Ikan, hanya pada hari setelah putus
}

/// Satu sesi misi selesai, sebagai masukan perhitungan menit harian.
class StreakActivity {
  const StreakActivity({
    required this.sessionKey,
    required this.completedAt,
    required this.minutes,
    this.roleId = '',
  });

  /// `mission_runs.id`, atau misi + menit selesai untuk data lama tanpa run.
  final String sessionKey;
  final DateTime completedAt;
  final int minutes;

  /// Peran misi sesi ini (ringkasan Profil 06).
  final String roleId;
}

/// Total menit per hari (Asia/Jakarta), tiap sesi dihitung sekali.
Map<DateTime, int> minutesByDay(Iterable<StreakActivity> activities) {
  final seen = <String>{};
  final out = <DateTime, int>{};
  for (final a in activities) {
    if (!seen.add(a.sessionKey)) continue;
    final day = MiroDate.dayOf(a.completedAt);
    out[day] = (out[day] ?? 0) + (a.minutes < 0 ? 0 : a.minutes);
  }
  return out;
}

/// Keadaan satu hari di baris 7 kristal (CrystalWeek, HANDOFF 02/45).
enum DayStatus { done, today, missed, freeze, future }

/// Hasil perhitungan streak akun.
class StreakState {
  const StreakState({
    required this.count,
    required this.todayMinutes,
    required this.goal,
    required this.week,
    required this.brokenOn,
  });

  /// Hari beruntun saat ini. Tetap hidup sampai hari ini berakhir walau
  /// target hari ini belum tercapai.
  final int count;
  final int todayMinutes;
  final int goal;

  /// Senin sampai Minggu minggu ini.
  final List<DayStatus> week;

  /// Hari terlewat (tanpa pembeku) yang memutus streak kemarin, atau
  /// `null`. Dipakai layar 45 "Streak terhenti".
  final DateTime? brokenOn;

  bool get todayMet => todayMinutes >= goal;
  int get minutesLeft => todayMet ? 0 : goal - todayMinutes;

  /// Angka streak jika target hari ini tercapai ("5 menit lagi jadi 13").
  int get countIfTodayMet => todayMet ? count : count + 1;
}

/// Hitung streak untuk hari [today] (hasil `MiroDate.dayOf`).
///
/// [frozenDays] hari yang dilindungi pembeku (dari `streak_events`),
/// [restoredDays] hari yang dipulihkan dengan ikan.
StreakState computeStreak({
  required Map<DateTime, int> minutesByDay,
  required int goal,
  required DateTime today,
  Set<DateTime> frozenDays = const {},
  Set<DateTime> restoredDays = const {},
}) {
  final safeGoal = goal <= 0 ? 1 : goal;
  bool met(DateTime d) =>
      (minutesByDay[d] ?? 0) >= safeGoal || restoredDays.contains(d);

  // Hitung mundur mulai kemarin; hari ini menambah jika sudah tercapai.
  var count = met(today) ? 1 : 0;
  var day = MiroDate.previous(today);
  DateTime? brokenOn;
  final earliest = minutesByDay.keys.isEmpty
      ? today
      : minutesByDay.keys.reduce((a, b) => a.isBefore(b) ? a : b);
  while (!day.isBefore(earliest)) {
    if (met(day)) {
      count++;
    } else if (!frozenDays.contains(day)) {
      // Putus. Hanya dilaporkan jika putusnya kemarin dan sebelumnya ada
      // streak (layar 45 muncul sekali, tepat setelah kejadian).
      if (MiroDate.daysBetween(day, today) == 1 &&
          met(MiroDate.previous(day))) {
        brokenOn = day;
      }
      break;
    }
    day = MiroDate.previous(day);
  }

  final monday = MiroDate.weekStart(today);
  final week = <DayStatus>[
    for (var i = 0; i < 7; i++)
      _statusOf(
        DateTime.utc(monday.year, monday.month, monday.day + i),
        today,
        met,
        frozenDays,
      ),
  ];

  return StreakState(
    count: count,
    todayMinutes: minutesByDay[today] ?? 0,
    goal: safeGoal,
    week: week,
    brokenOn: brokenOn,
  );
}

DayStatus _statusOf(
  DateTime d,
  DateTime today,
  bool Function(DateTime) met,
  Set<DateTime> frozen,
) {
  if (d.isAfter(today)) return DayStatus.future;
  if (met(d)) return DayStatus.done;
  if (d == today) return DayStatus.today;
  if (frozen.contains(d)) return DayStatus.freeze;
  return DayStatus.missed;
}

/// Hari terlewat yang otomatis dilindungi pembeku saat app dibuka
/// (PRD F9): hari-hari antara aktivitas terakhir dan kemarin yang tidak
/// tercapai, paling banyak [freezesAvailable], dimulai dari yang terlama.
/// Jika hari terlewat lebih banyak dari pembeku, tidak ada yang dipakai
/// (streak tetap putus; pembeku tidak terbuang percuma).
List<DateTime> freezesToApply({
  required Map<DateTime, int> minutesByDay,
  required int goal,
  required DateTime today,
  required int freezesAvailable,
  Set<DateTime> alreadyFrozen = const {},
}) {
  if (freezesAvailable <= 0) return const [];
  final safeGoal = goal <= 0 ? 1 : goal;

  // Hari tercapai terakhir sebelum hari ini. Tanpa itu, tidak ada streak
  // yang perlu dilindungi.
  DateTime? lastMet;
  for (final entry in minutesByDay.entries) {
    if (entry.value >= safeGoal && entry.key.isBefore(today)) {
      if (lastMet == null || entry.key.isAfter(lastMet)) lastMet = entry.key;
    }
  }
  if (lastMet == null) return const [];

  final missed = <DateTime>[];
  for (var d = MiroDate.previous(today);
      d.isAfter(lastMet);
      d = MiroDate.previous(d)) {
    if (!alreadyFrozen.contains(d)) missed.add(d);
  }
  if (missed.isEmpty || missed.length > freezesAvailable) return const [];
  return missed.reversed.toList();
}

/// Bisakah streak yang putus pada [brokenOn] dipulihkan sekarang? Hanya
/// pada hari tepat setelah hari yang terlewat (24 jam pertama) dan jika
/// ikan cukup (PRD F9, layar 45).
bool canRestoreStreak({
  required DateTime brokenOn,
  required DateTime today,
  required int fish,
}) =>
    MiroDate.daysBetween(brokenOn, today) == 1 &&
    fish >= StreakRules.restoreCost;

/// Bisakah membeli satu Pembeku Streak lagi?
bool canBuyFreeze({required int fish, required int owned}) =>
    owned < StreakRules.maxFreezes && fish >= StreakRules.freezeCost;

/// Rekor streak terpanjang ("Rekor 21"): deret hari tercapai terpanjang;
/// hari pembeku menyambung deret tanpa menambah hitungan (sama dengan
/// [computeStreak]).
int longestStreak({
  required Map<DateTime, int> minutesByDay,
  required int goal,
  Set<DateTime> frozenDays = const {},
  Set<DateTime> restoredDays = const {},
}) {
  final safeGoal = goal <= 0 ? 1 : goal;
  final met = <DateTime>{
    for (final e in minutesByDay.entries)
      if (e.value >= safeGoal) e.key,
    ...restoredDays,
  };
  if (met.isEmpty) return 0;
  final days = met.toList()..sort();
  var best = 0;
  var run = 0;
  DateTime? last;
  for (final d in days) {
    if (last == null) {
      run = 1;
    } else {
      // Hari kosong di antara dua hari tercapai harus semuanya pembeku.
      var gapOk = true;
      var g = MiroDate.previous(d);
      while (g.isAfter(last)) {
        if (!frozenDays.contains(g)) {
          gapOk = false;
          break;
        }
        g = MiroDate.previous(g);
      }
      run = gapOk ? run + 1 : 1;
    }
    if (run > best) best = run;
    last = d;
  }
  return best;
}

/// Status satu hari di kalender bulan (11).
DayStatus dayStatus({
  required DateTime day,
  required DateTime today,
  required Map<DateTime, int> minutesByDay,
  required int goal,
  Set<DateTime> frozenDays = const {},
  Set<DateTime> restoredDays = const {},
}) {
  final safeGoal = goal <= 0 ? 1 : goal;
  return _statusOf(
    day,
    today,
    (d) => (minutesByDay[d] ?? 0) >= safeGoal || restoredDays.contains(d),
    frozenDays,
  );
}
