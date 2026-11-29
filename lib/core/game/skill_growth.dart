/// Perkembangan skill per periode (layar 20). Fungsi murni.
library;

/// Satu sesi dengan poin skill.
class SkillEvent {
  const SkillEvent({required this.at, required this.skills, this.roleId = ''});

  final DateTime at;
  final Map<String, int> skills;
  final String roleId;
}

class SkillGrowth {
  const SkillGrowth({
    required this.now,
    required this.before,
    required this.gains,
    required this.missions,
    required this.topRole,
  });

  /// Total poin sekarang per skill.
  final Map<String, int> now;

  /// Total poin di awal periode (pembanding radar, garis putus-putus).
  final Map<String, int> before;

  /// Poin yang didapat selama periode.
  final Map<String, int> gains;

  /// Jumlah sesi di periode.
  final int missions;

  /// Peran paling sering dimainkan di periode, atau `null`.
  final String? topRole;

  /// Skill dengan kenaikan terbesar, `null` jika tidak ada kenaikan.
  String? get topSkill {
    final s = gains.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return s.firstOrNull?.key;
  }

  /// Skill dengan total terendah (saran latihan).
  String? get weakestSkill {
    final s = now.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
    return s.firstOrNull?.key;
  }
}

/// [totals] = poin total sekarang (`child_stats`). [events] dipakai untuk
/// kenaikan sejak [since]. Total sebelum periode tidak pernah negatif
/// (data lama bisa tidak lengkap).
SkillGrowth skillGrowth({
  required List<String> skills,
  required Map<String, int> totals,
  required List<SkillEvent> events,
  required DateTime since,
}) {
  final gains = {for (final s in skills) s: 0};
  final roles = <String, int>{};
  var missions = 0;
  for (final e in events) {
    if (e.at.isBefore(since)) continue;
    missions++;
    if (e.roleId.isNotEmpty) roles[e.roleId] = (roles[e.roleId] ?? 0) + 1;
    for (final s in e.skills.entries) {
      if (gains.containsKey(s.key) && s.value > 0) {
        gains[s.key] = gains[s.key]! + s.value;
      }
    }
  }
  final now = {for (final s in skills) s: totals[s] ?? 0};
  final topRole = (roles.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value)))
      .firstOrNull
      ?.key;
  return SkillGrowth(
    now: now,
    before: {
      for (final s in skills) s: (now[s]! - gains[s]!).clamp(0, 1 << 30),
    },
    gains: gains,
    missions: missions,
    topRole: topRole,
  );
}
