/// Tanggal lokal MiRO (CODE_QUALITY §2: pergantian hari Asia/Jakarta).
///
/// Asia/Jakarta = UTC+7 tetap (tanpa daylight saving), jadi cukup geser 7
/// jam tanpa paket zona waktu. Semua aturan harian (streak, target harian,
/// tantangan) memakai [dayOf] agar pergantian hari sama di semua HP,
/// apa pun zona waktu perangkatnya.
abstract final class MiroDate {
  static const jakartaOffset = Duration(hours: 7);

  /// Hari kalender di Asia/Jakarta untuk waktu [t] (zona apa pun), sebagai
  /// `DateTime.utc(y, m, d)` agar mudah dibandingkan dan dijadikan kunci map.
  static DateTime dayOf(DateTime t) {
    final local = t.toUtc().add(jakartaOffset);
    return DateTime.utc(local.year, local.month, local.day);
  }

  /// Hari sebelumnya.
  static DateTime previous(DateTime day) => DateTime.utc(
        day.year,
        day.month,
        day.day - 1,
      );

  /// Selisih hari kalender `b - a` (keduanya hasil [dayOf]).
  static int daysBetween(DateTime a, DateTime b) =>
      DateTime.utc(b.year, b.month, b.day)
          .difference(DateTime.utc(a.year, a.month, a.day))
          .inDays;

  /// Senin di minggu yang memuat [day] (kalender MiRO mulai Senin, HANDOFF 11).
  static DateTime weekStart(DateTime day) =>
      DateTime.utc(day.year, day.month, day.day - (day.weekday - 1));
}
