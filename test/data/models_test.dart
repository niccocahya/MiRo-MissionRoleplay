import 'package:flutter_test/flutter_test.dart';
import 'package:miro_app/data/models/json_read.dart';
import 'package:miro_app/data/models/models.dart';

/// QA §3: parsing tahan data lama (null, tipe berbeda, kolom belum ada).
void main() {
  group('json_read', () {
    test('readInt dari berbagai bentuk', () {
      expect(readInt(15), 15);
      expect(readInt(15.6), 16);
      expect(readInt('15'), 15);
      expect(readInt('15.0'), 15);
      expect(readInt('abc', fallback: 7), 7);
      expect(readInt(null), 0);
      expect(readIntOrNull(null), isNull);
      expect(readIntOrNull('x'), isNull);
      expect(readIntOrNull('3'), 3);
    });

    test('firstIntIn membaca angka di teks durasi lama', () {
      expect(firstIntIn('15 menit'), 15);
      expect(firstIntIn('10-15 mnt'), 10);
      expect(firstIntIn(20), 20);
      expect(firstIntIn('tanpa angka'), isNull);
      expect(firstIntIn(null), isNull);
    });

    test('readBool, readDate, readString', () {
      expect(readBool('t'), isTrue);
      expect(readBool(0), isFalse);
      expect(readBool('aneh', fallback: true), isTrue);
      expect(readDate('2026-11-27T10:00:00Z'), DateTime.utc(2026, 11, 27, 10));
      expect(readDate(''), isNull);
      expect(readString(12), '12');
      expect(readStringOrNull(''), isNull);
    });

    test('readStringList dari list campuran dan teks berkoma', () {
      expect(readStringList(['a', null, ' ', 'b']), ['a', 'b']);
      expect(readStringList('a, b,,c'), ['a', 'b', 'c']);
      expect(readStringList(42), isEmpty);
    });

    test('readIntMap menerima nilai teks', () {
      expect(
        readIntMap({'motoric': '3', 'cognitive': 2.0}),
        {'motoric': 3, 'cognitive': 2},
      );
      expect(readIntMap('bukan map'), isEmpty);
    });
  });

  group('Account', () {
    test('baris parents lama (sebelum migrasi) = paket keluarga legacy (H1)',
        () {
      final a = Account.fromJson({
        'id': 'u1',
        'full_name': 'Dinda',
        'email': 'dinda@contoh.id',
        'language_code': 'id',
      });
      expect(a.type, AccountType.parent);
      expect(a.plan, Plan.family);
      expect(a.planSource, 'legacy');
      expect(a.dailyGoalMinutes, 15);
      expect(a.fish, 0);
      expect(a.hasFamilyFeatures, isTrue);
    });

    test('baris setelah migrasi dengan nilai teks dan batas', () {
      final a = Account.fromJson({
        'id': 'u2',
        'full_name': null,
        'account_type': 'teacher',
        'plan': 'free',
        'daily_goal_minutes': '30',
        'fish': -10,
        'streak_freezes': 9,
      });
      expect(a.isTeacher, isTrue);
      expect(a.plan, Plan.free);
      expect(a.name, '');
      expect(a.dailyGoalMinutes, 30);
      expect(a.fish, 0);
      expect(a.streakFreezes, 2);
    });
  });

  group('ChildProfile', () {
    test('baris children lama + kuesioner dengan alias bahasa Indonesia', () {
      final c = ChildProfile.fromJson(
        {
          'id': 'c1',
          'name': 'Rafi',
          'age': '6',
          'total_xp': 130,
          'avatar_url': null,
        },
        questionnaire: {
          'interests': 'menggambar, musik',
          'learning_styles': ['visual'],
          'parent_goals': ['kognitif', 'motorik', 'komunikasi'],
        },
      );
      expect(c.age, 6);
      expect(c.interests, ['menggambar', 'musik']);
      // "komunikasi" bukan skill MiRO (F2) dan dibuang.
      expect(c.focusSkills, ['cognitive', 'motoric']);
      expect(c.level.level, 3);
      expect(c.colorIndex, inInclusiveRange(0, 5));
    });

    test('usia di luar 2 sampai 10 dibatasi, XP null = 0', () {
      final c = ChildProfile.fromJson(
        {'id': 'c2', 'name': 'Dimas', 'age': 14, 'total_xp': null},
      );
      expect(c.age, 10);
      expect(c.totalXp, 0);
    });
  });

  group('MissionData', () {
    test('baris missions_master lama: durasi teks, xp 10 → 20, skill alias',
        () {
      final m = MissionData.fromJson({
        'id': 'chef_3',
        'role_id': 'chef',
        'title_id': 'Membuat Bola Biskuit',
        'title_en': null,
        'duration': '15 menit',
        'xp_reward': 10,
        'skills_reward': {'motorik': '3', 'cognitive': 2},
        'steps_id': ['Hancurkan!', 'Campur dan bentuk'],
      });
      expect(m.durationMinutes, 15);
      // xp_reward 10 dari data lama tetap dipakai apa adanya sampai migrasi
      // menaikkannya; hanya nilai kosong/0 yang memakai default 20.
      expect(m.xpReward, 10);
      expect(m.skillsReward, {'motoric': 3, 'cognitive': 2});
      expect(m.title('en'), 'Membuat Bola Biskuit');
      expect(m.steps('id'), hasLength(2));
      expect(m.steps('en').first.text, 'Hancurkan!');
      expect(m.isCapstone, isFalse);
      expect(m.asCapstone().isCapstone, isTrue);
    });

    test('durasi gagal parse = 10, xp kosong pada Puncak = 60', () {
      final m = MissionData.fromJson({
        'id': 'x',
        'role_id': 'doctor',
        'duration': 'sebentar',
        'xp_reward': null,
        'is_capstone': 'true',
      });
      expect(m.durationMinutes, 10);
      expect(m.xpReward, 60);
    });
  });

  test('MissionLog: status replayed bukan completed, run_id null di data lama',
      () {
    final l = MissionLog.fromJson({
      'id': 'l1',
      'child_id': 'c1',
      'mission_id': 'm1',
      'role_id': 'chef',
      'status': 'replayed',
      'completed_at': '2026-11-27T03:00:00Z',
      'earned_xp': '0',
    });
    expect(l.completed, isFalse);
    expect(l.runId, isNull);
    expect(l.completedAt, DateTime.utc(2026, 11, 27, 3));
  });
}
