/// Rekomendasi peran dan misi (PRD §6). Fungsi murni.
library;

/// Data misi minimal yang dibutuhkan rekomendasi.
class MissionFacts {
  const MissionFacts({
    required this.id,
    required this.roleId,
    required this.skillWeights,
    this.ageMin,
    this.ageMax,
  });

  final String id;
  final String roleId;

  /// Bobot per skill (`missions_master.skills_reward`).
  final Map<String, int> skillWeights;
  final int? ageMin;
  final int? ageMax;
}

/// Profil anak minimal untuk rekomendasi.
class ChildFacts {
  const ChildFacts({
    required this.age,
    this.focusSkills = const [],
    this.skillPoints = const {},
    this.interestRoles = const [],
  });

  final int age;

  /// Keahlian yang ingin dilatih (setup 26, `questionnaires.parent_goals`).
  final List<String> focusSkills;

  /// Poin skill sekarang (`child_stats`).
  final Map<String, int> skillPoints;

  /// Peran yang cocok dengan kegiatan kesukaan (setup 24).
  final List<String> interestRoles;
}

/// Keahlian fokus dengan poin paling rendah (PRD §6 baris 1). `null` jika
/// anak tidak memilih keahlian fokus.
String? weakestFocusSkill(ChildFacts child) {
  if (child.focusSkills.isEmpty) return null;
  final sorted = [...child.focusSkills]..sort((a, b) {
      final byPoints = (child.skillPoints[a] ?? 0).compareTo(
        child.skillPoints[b] ?? 0,
      );
      // Seri: ikuti urutan pilihan orang tua agar hasil stabil.
      return byPoints != 0
          ? byPoints
          : child.focusSkills
              .indexOf(a)
              .compareTo(child.focusSkills.indexOf(b));
    });
  return sorted.first;
}

/// Usia acuan untuk satu anak atau mode "Semua anak": usia termuda
/// (irisan rentang usia, PRD F4).
int referenceAge(List<ChildFacts> children) =>
    children.map((c) => c.age).reduce((a, b) => a < b ? a : b);

bool _fitsAge(MissionFacts m, int age) =>
    (m.ageMin == null || age >= m.ageMin!) &&
    (m.ageMax == null || age <= m.ageMax!);

/// Peran yang dibuka pertama di Beranda (PRD F4, §6): peran dengan total
/// bobot tertinggi pada keahlian fokus terlemah; seri dipecah oleh peran
/// kesukaan, lalu urutan [roleOrder]. Untuk "Semua anak", gabungkan anak.
String recommendRole({
  required List<ChildFacts> children,
  required List<MissionFacts> missions,
  required List<String> roleOrder,
}) {
  assert(roleOrder.isNotEmpty);
  if (children.isEmpty) return roleOrder.first;

  final age = referenceAge(children);
  final weak = children.map(weakestFocusSkill).whereType<String>().toSet();
  final interests = children.expand((c) => c.interestRoles).toSet();

  int score(String roleId) =>
      missions.where((m) => m.roleId == roleId && _fitsAge(m, age)).fold(
          0,
          (sum, m) =>
              sum +
              weak.fold(0, (s, skill) => s + (m.skillWeights[skill] ?? 0)),);

  final ranked = [...roleOrder]..sort((a, b) {
      final byScore = score(b).compareTo(score(a));
      if (byScore != 0) return byScore;
      final byInterest = (interests.contains(b) ? 1 : 0).compareTo(
        interests.contains(a) ? 1 : 0,
      );
      if (byInterest != 0) return byInterest;
      return roleOrder.indexOf(a).compareTo(roleOrder.indexOf(b));
    });
  return ranked.first;
}

/// Urutan tab peran: peran kesukaan dulu (PRD §6 baris 2), sisanya urutan
/// asal.
List<String> orderRoles({
  required List<String> roleOrder,
  required List<String> interestRoles,
}) =>
    [
      ...roleOrder.where(interestRoles.contains),
      ...roleOrder.where((r) => !interestRoles.contains(r)),
    ];

/// Peran yang cocok untuk satu kesukaan anak (layar 24, PRD §6 baris 2).
/// Kunci lama dari kuesioner lama ikut dipetakan.
String? roleForInterest(String interest) => switch (interest.toLowerCase()) {
      'masak' || 'memasak' || 'cooking' => 'chef',
      'gambar' || 'menggambar' || 'drawing' || 'musik' || 'music' =>
        'artist',
      'baca' || 'membaca' || 'reading' || 'bicara' || 'speaking' => 'teacher',
      'olahraga' || 'sport' || 'sports' => 'athlete',
      'dokter' || 'merawat' || 'doctor' => 'doctor',
      _ => null,
    };
