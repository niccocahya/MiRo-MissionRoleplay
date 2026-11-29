import 'package:flutter_test/flutter_test.dart';
import 'package:miro_app/core/game/badges.dart';
import 'package:miro_app/core/game/class_stats.dart';
import 'package:miro_app/core/game/mission_run.dart';
import 'package:miro_app/core/game/quests.dart';
import 'package:miro_app/core/game/recommend.dart';

void main() {
  group('awardBadges', () {
    test('naik tier dari perunggu ke perak', () {
      final out = awardBadges(
        countsAfter: {'chef_diligent': 10},
        awarded: {'chef_diligent': BadgeTier.bronze},
      );
      expect(
        out,
        [const BadgeAward(badgeId: 'chef_diligent', tier: BadgeTier.silver)],
      );
    });

    test('tidak memberi dua kali', () {
      expect(
        awardBadges(
          countsAfter: {'chef_diligent': 12},
          awarded: {'chef_diligent': BadgeTier.silver},
        ),
        isEmpty,
      );
    });

    test('lompat langsung ke emas jika hitungan besar (data lama)', () {
      final out =
          awardBadges(countsAfter: {'consistent': 120}, awarded: const {});
      expect(out.single.tier, BadgeTier.gold);
    });

    test('tierFor dan nextTarget', () {
      const def = BadgeDef(id: 'x', bronze: 3, silver: 10, gold: 25);
      expect(def.tierFor(2), BadgeTier.none);
      expect(def.nextTarget(2), 3);
      expect(def.nextTarget(3), 10);
      expect(def.nextTarget(24), 25);
      expect(def.nextTarget(25), isNull);
      const a = BadgeAward(badgeId: 'x', tier: BadgeTier.gold);
      expect(
        a.hashCode,
        const BadgeAward(badgeId: 'x', tier: BadgeTier.gold).hashCode,
      );
      expect(a.toString(), contains('gold'));
    });
  });

  group('tantangan harian dan peti', () {
    test('orang tua multi-anak mendapat "main bersama", guru "kerja kelompok"',
        () {
      expect(
        questsForDay(isTeacher: false, childCount: 2).last.kind,
        QuestKind.playTogether,
      );
      expect(
        questsForDay(isTeacher: true, childCount: 0).last.kind,
        QuestKind.groupWork,
      );
      expect(
        questsForDay(isTeacher: false, childCount: 1).last.kind,
        QuestKind.newRoleThisWeek,
      );
    });

    test('progres dibatasi target, peti terbuka jika semua selesai', () {
      final quests = questsForDay(isTeacher: false, childCount: 1);
      const partial = QuestCounters(missions: 3, photos: 0);
      expect(questProgress(quests.first, partial), 1);
      expect(chestUnlocked(quests, partial), isFalse);
      const all = QuestCounters(missions: 1, photos: 2, newRolesThisWeek: 1);
      expect(chestUnlocked(quests, all), isTrue);
      expect(chestUnlocked(const [], all), isFalse);
      expect(
        questProgress(
          const Quest(kind: QuestKind.groupWork, target: 1, fish: 1),
          const QuestCounters(groupSessions: 1),
        ),
        1,
      );
      expect(
        questProgress(
          const Quest(kind: QuestKind.playTogether, target: 1, fish: 1),
          const QuestCounters(togetherSessions: 1),
        ),
        1,
      );
    });

    test('isi peti deterministik per seed, 10 sampai 30 ikan', () {
      for (var seed = 0; seed < 200; seed++) {
        final a = openChest(seed: seed, canReceiveFreeze: false);
        expect(a.freeze, isFalse);
        expect(a.fish, inInclusiveRange(10, 30));
        expect(openChest(seed: seed, canReceiveFreeze: false).fish, a.fish);
      }
      final withFreeze =
          List.generate(200, (s) => openChest(seed: s, canReceiveFreeze: true));
      expect(withFreeze.any((r) => r.freeze), isTrue);
    });
  });

  group('recommendRole', () {
    const missions = [
      MissionFacts(id: 'c1', roleId: 'chef', skillWeights: {'motoric': 3}),
      MissionFacts(
        id: 'd1',
        roleId: 'doctor',
        skillWeights: {'cognitive': 3, 'empathy': 2},
      ),
      MissionFacts(
        id: 'a1',
        roleId: 'artist',
        skillWeights: {'creativity': 3},
        ageMin: 6,
      ),
    ];
    const order = ['doctor', 'chef', 'artist', 'teacher', 'athlete'];

    test('keahlian fokus dengan poin terendah', () {
      const child = ChildFacts(
        age: 6,
        focusSkills: ['cognitive', 'motoric'],
        skillPoints: {'cognitive': 10, 'motoric': 2},
      );
      expect(weakestFocusSkill(child), 'motoric');
      expect(
        recommendRole(
          children: [child],
          missions: missions,
          roleOrder: order,
        ),
        'chef',
      );
    });

    test('tanpa keahlian fokus: peran kesukaan, lalu urutan asal', () {
      expect(weakestFocusSkill(const ChildFacts(age: 5)), isNull);
      expect(
        recommendRole(
          children: const [
            ChildFacts(age: 5, interestRoles: ['athlete']),
          ],
          missions: missions,
          roleOrder: order,
        ),
        'athlete',
      );
      expect(
        recommendRole(
          children: const [],
          missions: missions,
          roleOrder: order,
        ),
        'doctor',
      );
    });

    test('mode Semua anak memakai irisan usia (anak termuda)', () {
      const kids = [
        ChildFacts(age: 7, focusSkills: ['creativity']),
        ChildFacts(age: 4, focusSkills: ['creativity']),
      ];
      expect(referenceAge(kids), 4);
      // Misi Seniman butuh usia 6+, jadi tidak dihitung untuk anak 4 tahun.
      expect(
        recommendRole(children: kids, missions: missions, roleOrder: order),
        'doctor',
      );
    });

    test('seri di poin: urutan pilihan orang tua', () {
      const child = ChildFacts(age: 6, focusSkills: ['empathy', 'cognitive']);
      expect(weakestFocusSkill(child), 'empathy');
    });

    test('orderRoles: kesukaan dulu', () {
      expect(
        orderRoles(roleOrder: order, interestRoles: ['artist']).first,
        'artist',
      );
    });
  });

  group('statistik kelas', () {
    test('< 3 sesi tersembunyi', () {
      expect(classStatsVisible(2), isFalse);
      expect(classStatsVisible(3), isTrue);
      expect(
        aggregateClassStats(
          const [ClassSession(roleId: 'chef', minutes: 15, attendees: 20)],
        ),
        isNull,
      );
    });

    test('agregat tanpa data siswa', () {
      final stats = aggregateClassStats(const [
        ClassSession(
          roleId: 'chef',
          minutes: 15,
          attendees: 20,
          skillPoints: {'motoric': 3},
          mood: 4,
        ),
        ClassSession(
          roleId: 'chef',
          minutes: 15,
          attendees: 22,
          skillPoints: {'motoric': 3},
        ),
        ClassSession(roleId: 'doctor', minutes: 10, attendees: 24, mood: 5),
      ])!;
      expect(stats.sessions, 3);
      expect(stats.totalMinutes, 40);
      expect(stats.averageAttendance, 22);
      expect(stats.skillCoverage['motoric'], 6);
      expect(stats.averageMood, 4.5);
      expect(stats.unplayedRoles(['chef', 'doctor', 'artist']), ['artist']);
    });
  });

  group('applyMissionRun', () {
    const mission = RunMission(
      xpReward: 20,
      isCapstone: false,
      skillsReward: {'motoric': 3, 'cognitive': 2, 'empathy': 0},
    );

    test('XP dan poin skill ke SETIAP peserta, tidak dibagi', () {
      final out = applyMissionRun(
        mission: mission,
        hasPhoto: true,
        hasReflection: false,
        participants: const [
          ParticipantBefore(
            childId: 'rafi',
            totalXp: 30,
            alreadyCompleted: false,
            playedToday: false,
          ),
          ParticipantBefore(
            childId: 'nara',
            totalXp: 0,
            alreadyCompleted: false,
            playedToday: true,
          ),
        ],
      );
      expect(out[0].xp.total, 30); // 20 + foto 5 + pertama hari ini 5
      expect(out[1].xp.total, 25); // 20 + foto 5
      expect(out[0].skillGains, {'motoric': 3, 'cognitive': 2});
      expect(out[1].skillGains, {'motoric': 3, 'cognitive': 2});
      expect(out[0].leveledUp, isTrue); // 30 → 60 melewati 40
      expect(out[1].leveledUp, isFalse);
    });

    test('Misi Puncak 60 XP', () {
      final out = applyMissionRun(
        mission: const RunMission(
          xpReward: null,
          isCapstone: true,
          skillsReward: {},
        ),
        hasPhoto: false,
        hasReflection: true,
        participants: const [
          ParticipantBefore(
            childId: 'x',
            totalXp: 0,
            alreadyCompleted: false,
            playedToday: true,
          ),
        ],
      );
      expect(out.single.xp.total, 65);
    });

    test('anak yang mengulang misi tidak mendapat apa-apa', () {
      final out = applyMissionRun(
        mission: mission,
        hasPhoto: true,
        hasReflection: true,
        participants: const [
          ParticipantBefore(
            childId: 'x',
            totalXp: 50,
            alreadyCompleted: true,
            playedToday: false,
          ),
        ],
      );
      expect(out.single.xp.total, 0);
      expect(out.single.skillGains, isEmpty);
      expect(out.single.isReplay, isTrue);
      expect(out.single.totalXpAfter, 50);
    });

    test('XP negatif di data lama diperlakukan 0', () {
      final out = applyMissionRun(
        mission: mission,
        hasPhoto: false,
        hasReflection: false,
        participants: const [
          ParticipantBefore(
            childId: 'x',
            totalXp: -5,
            alreadyCompleted: false,
            playedToday: true,
          ),
        ],
      );
      expect(out.single.totalXpBefore, 0);
    });
  });
}
