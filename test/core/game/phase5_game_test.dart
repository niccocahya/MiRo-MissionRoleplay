import 'package:flutter_test/flutter_test.dart';
import 'package:miro_app/core/game/quests.dart';
import 'package:miro_app/core/game/skill_growth.dart';
import 'package:miro_app/core/utils/miro_date.dart';

void main() {
  // Jumat 27 Nov 2026, 12.00 WIB.
  final today = DateTime.utc(2026, 11, 27);
  QuestLog log(String key, String role, String child, DateTime at) =>
      QuestLog(sessionKey: key, roleId: role, childId: child, completedAt: at);

  test('countQuests: sesi dihitung sekali, main bersama, peran minggu ini', () {
    final c = countQuests(
      logs: [
        // Sesi hari ini dua anak (dua baris log, satu sesi).
        log('r1', 'chef', 'rafi', DateTime.utc(2026, 11, 27, 3)),
        log('r1', 'chef', 'nara', DateTime.utc(2026, 11, 27, 3)),
        // Sesi hari ini satu anak.
        log('r2', 'doctor', 'rafi', DateTime.utc(2026, 11, 27, 4)),
        // 23.30 WIB kemarin (16.30 UTC) bukan hari ini.
        log('r3', 'artist', 'rafi', DateTime.utc(2026, 11, 26, 16, 30)),
        // Minggu lalu: peran chef pertama kali.
        log('r0', 'chef', 'rafi', DateTime.utc(2026, 11, 18, 3)),
      ],
      today: today,
      dayOf: MiroDate.dayOf,
      weekStart: MiroDate.weekStart(today),
      photos: 2,
    );
    expect(c.missions, 2);
    expect(c.togetherSessions, 1);
    expect(c.photos, 2);
    expect(c.rolesThisWeek, 3); // chef, doctor, artist
    expect(c.newRolesThisWeek, 2); // doctor dan artist baru minggu ini
  });

  test('peti terbuka hanya jika semua tantangan selesai', () {
    final quests = questsForDay(isTeacher: false, childCount: 2);
    expect(quests.map((q) => q.kind), contains(QuestKind.playTogether));
    expect(
      chestUnlocked(
        quests,
        const QuestCounters(missions: 1, photos: 1, togetherSessions: 0),
      ),
      isFalse,
    );
    expect(
      chestUnlocked(
        quests,
        const QuestCounters(missions: 1, photos: 1, togetherSessions: 1),
      ),
      isTrue,
    );
  });

  test('skillGrowth: kenaikan periode, pembanding, skill teratas', () {
    final since = DateTime.utc(2026, 11, 23);
    final g = skillGrowth(
      skills: const ['motoric', 'cognitive', 'empathy'],
      totals: const {'motoric': 20, 'cognitive': 4, 'empathy': 1},
      events: [
        SkillEvent(
          at: DateTime.utc(2026, 11, 25),
          skills: const {'motoric': 3, 'cognitive': 2, 'lain': 9},
          roleId: 'athlete',
        ),
        SkillEvent(
          at: DateTime.utc(2026, 11, 26),
          skills: const {'motoric': 3},
          roleId: 'athlete',
        ),
        // Sebelum periode: tidak dihitung.
        SkillEvent(
          at: DateTime.utc(2026, 11, 10),
          skills: const {'empathy': 5},
        ),
      ],
      since: since,
    );
    expect(g.gains, {'motoric': 6, 'cognitive': 2, 'empathy': 0});
    expect(g.before, {'motoric': 14, 'cognitive': 2, 'empathy': 1});
    expect(g.missions, 2);
    expect(g.topSkill, 'motoric');
    expect(g.weakestSkill, 'empathy');
    expect(g.topRole, 'athlete');
  });

  test('skillGrowth: total lama lebih kecil dari kenaikan tidak negatif', () {
    final g = skillGrowth(
      skills: const ['motoric'],
      totals: const {},
      events: [
        SkillEvent(
          at: DateTime.utc(2026, 11, 25),
          skills: const {'motoric': 3},
        ),
      ],
      since: DateTime.utc(2026, 11, 1),
    );
    expect(g.before['motoric'], 0);
    expect(g.topSkill, 'motoric');
  });
}
