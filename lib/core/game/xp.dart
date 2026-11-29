/// Aturan XP (PRD F8, DECISIONS H2). Fungsi murni.
///
/// `missions_master.xp_reward` adalah sumber kebenaran XP dasar misi
/// (setelah migrasi: misi biasa 20, Misi Puncak 60). Bonus ditambahkan di
/// atasnya dan ditulis ke `mission_logs.earned_xp` di baris yang sama
/// (H2), supaya `progress_repair_service` (jumlah `earned_xp`) tetap benar.
abstract final class XpRules {
  /// XP misi biasa jika data tidak punya nilai (default lama 10 → 20).
  static const missionDefault = 20;

  /// XP Misi Puncak (DECISIONS C7).
  static const capstone = 60;

  /// Bonus sekali per sesi jika ada foto momen (PRD F8).
  static const photoBonus = 5;

  /// Bonus mengisi refleksi.
  static const reflectionBonus = 5;

  /// Bonus misi pertama hari itu (per anak).
  static const firstOfDayBonus = 5;
}

/// Rincian XP satu anak untuk satu sesi misi.
class XpBreakdown {
  const XpBreakdown({
    required this.base,
    this.photo = 0,
    this.reflection = 0,
    this.firstOfDay = 0,
  });

  final int base;
  final int photo;
  final int reflection;
  final int firstOfDay;

  int get total => base + photo + reflection + firstOfDay;

  @override
  bool operator ==(Object other) =>
      other is XpBreakdown &&
      other.base == base &&
      other.photo == photo &&
      other.reflection == reflection &&
      other.firstOfDay == firstOfDay;

  @override
  int get hashCode => Object.hash(base, photo, reflection, firstOfDay);

  @override
  String toString() =>
      'XpBreakdown(base: $base, photo: $photo, reflection: $reflection, '
      'firstOfDay: $firstOfDay)';
}

/// XP untuk satu anak peserta. XP **tidak dibagi** antar peserta: setiap
/// anak menerima jumlah penuh (PRD F5).
///
/// [missionXp] dari `missions_master.xp_reward`; nilai ≤ 0 atau null
/// memakai default sesuai jenis misi. [isReplay] = misi ini sudah pernah
/// diselesaikan anak tersebut: tidak ada XP (sama dengan aturan lama
/// `status = 'replayed'`, mencegah "farming" XP).
XpBreakdown xpForRun({
  required int? missionXp,
  required bool isCapstone,
  bool hasPhoto = false,
  bool hasReflection = false,
  bool isFirstOfDay = false,
  bool isReplay = false,
}) {
  if (isReplay) return const XpBreakdown(base: 0);
  final base = (missionXp == null || missionXp <= 0)
      ? (isCapstone ? XpRules.capstone : XpRules.missionDefault)
      : missionXp;
  return XpBreakdown(
    base: base,
    photo: hasPhoto ? XpRules.photoBonus : 0,
    reflection: hasReflection ? XpRules.reflectionBonus : 0,
    firstOfDay: isFirstOfDay ? XpRules.firstOfDayBonus : 0,
  );
}
