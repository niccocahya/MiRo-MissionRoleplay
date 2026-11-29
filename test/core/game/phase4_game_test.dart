import 'package:flutter_test/flutter_test.dart';
import 'package:miro_app/core/game/badges.dart';
import 'package:miro_app/core/game/mission_path.dart';
import 'package:miro_app/core/game/recommend.dart';
import 'package:miro_app/core/game/streak.dart';
import 'package:miro_app/data/models/models.dart';

DateTime _d(int day) => DateTime.utc(2026, 11, day);

void main() {
  group('badgesForRun', () {
    test('misi ke-3 di satu peran memberi Perunggu', () {
      final won = badgesForRun(
        countsBefore: badgeCounts(completedPerRole: {'chef': 2}, streak: 1),
        countsAfter: badgeCounts(completedPerRole: {'chef': 3}, streak: 1),
      );
      expect(won, [
        const BadgeAward(badgeId: 'chef_diligent', tier: BadgeTier.bronze),
      ]);
    });

    test('tidak memberi ulang tingkat yang sudah ada', () {
      final won = badgesForRun(
        countsBefore: badgeCounts(completedPerRole: {'chef': 3}, streak: 6),
        countsAfter: badgeCounts(completedPerRole: {'chef': 4}, streak: 7),
      );
      expect(won, [
        const BadgeAward(badgeId: 'consistent', tier: BadgeTier.bronze),
      ]);
    });
  });

  group('longestStreak', () {
    test('deret terpanjang, pembeku menyambung', () {
      final m = {
        _d(1): 15, _d(2): 15, _d(3): 15, // 3
        _d(5): 15, _d(6): 15, // 4 kosong
        _d(10): 15, _d(12): 15, // 11 pembeku → 2
      };
      expect(longestStreak(minutesByDay: m, goal: 15), 3);
      expect(
        longestStreak(minutesByDay: m, goal: 15, frozenDays: {_d(4)}),
        5,
      );
      expect(longestStreak(minutesByDay: const {}, goal: 15), 0);
      expect(longestStreak(minutesByDay: {_d(1): 5}, goal: 0), 1);
    });
  });

  test('dayStatus mengikuti aturan kalender 11', () {
    final m = {_d(20): 20, _d(26): 5};
    DayStatus at(int day) => dayStatus(
          day: _d(day),
          today: _d(26),
          minutesByDay: m,
          goal: 15,
          frozenDays: {_d(21)},
        );
    expect(at(20), DayStatus.done);
    expect(at(21), DayStatus.freeze);
    expect(at(22), DayStatus.missed);
    expect(at(26), DayStatus.today);
    expect(at(27), DayStatus.future);
  });

  test('roleForInterest memetakan kunci baru dan lama', () {
    expect(roleForInterest('masak'), 'chef');
    expect(roleForInterest('Menggambar'), 'artist');
    expect(roleForInterest('baca'), 'teacher');
    expect(roleForInterest('olahraga'), 'athlete');
    expect(roleForInterest('lainnya'), isNull);
  });

  group('MissionStep (data lama)', () {
    test('objek {instructions, step_tips, image_url}', () {
      final steps = MissionStep.listFrom([
        {
          'instructions': ['Cuci tangan', 'Hancurkan biskuit'],
          'step_tips': ['Pelan-pelan'],
          'image_url': 'https://x/y.png',
        },
        {'title': 'Bentuk', 'tips': 'Satu tip'},
        42,
        null,
        {},
        '  ',
        'Teks biasa',
      ]);
      expect(steps, hasLength(3));
      expect(steps[0].text, 'Cuci tangan Hancurkan biskuit');
      expect(steps[0].tips, ['Pelan-pelan']);
      expect(steps[0].imageUrl, 'https://x/y.png');
      expect(steps[1].title, 'Bentuk');
      expect(steps[1].tips, ['Satu tip']);
      expect(steps[2].instructions, ['Teks biasa']);
      expect(MissionStep.listFrom('bukan list'), isEmpty);
    });

    test('bahasa kosong memakai bahasa lain', () {
      final m = MissionData.fromJson({
        'id': 'a',
        'role_id': 'chef',
        'title_id': 'A',
        'steps_id': [
          {
            'instructions': ['Satu'],
          },
        ],
        'steps_en': [],
        'age_min': 4,
        'age_max': '8',
      });
      expect(m.steps('en').single.text, 'Satu');
      expect(m.ageMin, 4);
      expect(m.ageMax, 8);
    });
  });

  test('missionStates: selesai, sempurna, aktif, terkunci', () {
    const ids = ['a', 'b', 'c', 'd', 'e'];
    final done = {'a', 'b', 'd'};
    expect(
      missionStates(
        missionIds: ids,
        isDone: done.contains,
        isPerfect: {'b'}.contains,
      ),
      [
        MissionRowState.done,
        MissionRowState.perfect,
        MissionRowState.active,
        MissionRowState.done,
        MissionRowState.locked,
      ],
    );
    expect(
      missionStates(
        missionIds: ids,
        isDone: (_) => false,
        isPerfect: (_) => false,
      ).first,
      MissionRowState.active,
    );
    expect(
      capstoneMissionsLeft(
        regularMissionIds: ['a', 'b', 'c', 'd'],
        isDone: done.contains,
      ),
      1,
    );
  });
}
