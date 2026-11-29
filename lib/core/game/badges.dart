/// Lencana bertingkat (PRD F11). Fungsi murni.
///
/// Lencana lama di data (`missions_master.achievement_reward_id` →
/// `child_achievements`) tetap berjalan apa adanya. Modul ini menambahkan
/// lencana pencapaian bertingkat Perunggu → Perak → Emas dari hitungan
/// (misi per peran, foto, streak).
library;

enum BadgeTier { none, bronze, silver, gold }

/// Definisi lencana bertingkat.
class BadgeDef {
  const BadgeDef({
    required this.id,
    required this.bronze,
    required this.silver,
    required this.gold,
  }) : assert(bronze < silver && silver < gold);

  /// Stabil, berbahasa Inggris (mis. `chef_diligent`).
  final String id;
  final int bronze;
  final int silver;
  final int gold;

  BadgeTier tierFor(int count) {
    if (count >= gold) return BadgeTier.gold;
    if (count >= silver) return BadgeTier.silver;
    if (count >= bronze) return BadgeTier.bronze;
    return BadgeTier.none;
  }

  /// Batas tingkat berikutnya (untuk "3/10"), atau `null` jika sudah Emas.
  int? nextTarget(int count) {
    if (count < bronze) return bronze;
    if (count < silver) return silver;
    if (count < gold) return gold;
    return null;
  }
}

/// Lencana bertingkat bawaan (PRD F11). Teks tampil ada di kamus
/// (`badge.<id>.title`).
const kTieredBadges = <BadgeDef>[
  BadgeDef(id: 'doctor_diligent', bronze: 3, silver: 10, gold: 25),
  BadgeDef(id: 'chef_diligent', bronze: 3, silver: 10, gold: 25),
  BadgeDef(id: 'artist_diligent', bronze: 3, silver: 10, gold: 25),
  BadgeDef(id: 'teacher_diligent', bronze: 3, silver: 10, gold: 25),
  BadgeDef(id: 'athlete_diligent', bronze: 3, silver: 10, gold: 25),
  BadgeDef(id: 'moment_keeper', bronze: 5, silver: 25, gold: 100),
  BadgeDef(id: 'consistent', bronze: 7, silver: 30, gold: 100),
];

/// Tingkat baru yang dicapai (naik tier) dari [before] ke [after].
class BadgeAward {
  const BadgeAward({required this.badgeId, required this.tier});

  final String badgeId;
  final BadgeTier tier;

  @override
  bool operator ==(Object other) =>
      other is BadgeAward && other.badgeId == badgeId && other.tier == tier;

  @override
  int get hashCode => Object.hash(badgeId, tier);

  @override
  String toString() => 'BadgeAward($badgeId, ${tier.name})';
}

/// Lencana yang naik tingkat. [awarded] berisi tingkat tertinggi yang sudah
/// pernah diberikan per lencana, sehingga lencana tidak pernah diberikan
/// dua kali (mis. saat data dihitung ulang).
List<BadgeAward> awardBadges({
  required Map<String, int> countsAfter,
  required Map<String, BadgeTier> awarded,
  List<BadgeDef> defs = kTieredBadges,
}) {
  final out = <BadgeAward>[];
  for (final def in defs) {
    final tier = def.tierFor(countsAfter[def.id] ?? 0);
    final had = awarded[def.id] ?? BadgeTier.none;
    if (tier.index > had.index) {
      out.add(BadgeAward(badgeId: def.id, tier: tier));
    }
  }
  return out;
}

/// Hitungan lencana satu anak (PRD F11): misi selesai per peran
/// (`{peran}_diligent`) dan streak akun (`consistent`).
Map<String, int> badgeCounts({
  required Map<String, int> completedPerRole,
  required int streak,
}) =>
    {
      for (final e in completedPerRole.entries) '${e.key}_diligent': e.value,
      'consistent': streak,
    };

/// Lencana yang naik tingkat karena satu sesi: tingkat sebelum sesi dianggap
/// sudah diberikan, jadi hasilnya sama walau dihitung ulang (idempoten).
List<BadgeAward> badgesForRun({
  required Map<String, int> countsBefore,
  required Map<String, int> countsAfter,
  List<BadgeDef> defs = kTieredBadges,
}) =>
    awardBadges(
      countsAfter: countsAfter,
      awarded: {
        for (final d in defs) d.id: d.tierFor(countsBefore[d.id] ?? 0),
      },
      defs: defs,
    );
