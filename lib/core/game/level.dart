/// Kurva level (PRD F8, DECISIONS B4). Fungsi murni.
///
/// XP untuk naik dari level n ke n+1 = `40 + 20 × (n − 1)`, tanpa batas
/// atas. Level selalu dihitung dari `children.total_xp` (DECISIONS H6),
/// tidak pernah disimpan.
library;

/// XP yang dibutuhkan untuk naik dari level [n] ke [n] + 1.
int xpForLevel(int n) {
  assert(n >= 1);
  return 40 + 20 * (n - 1);
}

/// Total XP kumulatif yang dibutuhkan untuk *mencapai* level [n].
/// Level 1 = 0, level 2 = 40, level 3 = 100, level 4 = 180.
int totalXpForLevel(int n) {
  assert(n >= 1);
  // Jumlah deret aritmetika xpForLevel(1..n-1) = 40(n-1) + 10(n-1)(n-2).
  final k = n - 1;
  return 40 * k + 10 * k * (k - 1);
}

/// Posisi XP dalam level.
class LevelInfo {
  const LevelInfo({
    required this.level,
    required this.xpIntoLevel,
    required this.xpForNext,
  });

  final int level;

  /// XP yang sudah terkumpul di level ini.
  final int xpIntoLevel;

  /// XP yang dibutuhkan untuk naik ke level berikutnya (lebar bar).
  final int xpForNext;

  /// 0 sampai 1, untuk bar XP.
  double get progress => xpForNext == 0 ? 0 : xpIntoLevel / xpForNext;

  @override
  bool operator ==(Object other) =>
      other is LevelInfo &&
      other.level == level &&
      other.xpIntoLevel == xpIntoLevel &&
      other.xpForNext == xpForNext;

  @override
  int get hashCode => Object.hash(level, xpIntoLevel, xpForNext);

  @override
  String toString() => 'LevelInfo(level: $level, xpIntoLevel: $xpIntoLevel, '
      'xpForNext: $xpForNext)';
}

/// Level dari total XP. Nilai negatif (data rusak) dianggap 0.
LevelInfo levelFromXp(int totalXp) {
  final xp = totalXp < 0 ? 0 : totalXp;
  var level = 1;
  var floor = 0;
  while (true) {
    final need = xpForLevel(level);
    if (xp < floor + need) {
      return LevelInfo(level: level, xpIntoLevel: xp - floor, xpForNext: need);
    }
    floor += need;
    level++;
  }
}

/// Jumlah level yang naik ketika XP berubah dari [before] ke [after]
/// (0 jika tidak naik).
int levelsGained(int before, int after) =>
    levelFromXp(after).level - levelFromXp(before).level;
