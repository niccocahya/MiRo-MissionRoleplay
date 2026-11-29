import 'package:flutter_test/flutter_test.dart';
import 'package:miro_app/core/game/level.dart';
import 'package:miro_app/core/game/xp.dart';

void main() {
  group('xpForLevel (40 + 20 × (n − 1))', () {
    test('level 1, 2, 7, 50', () {
      expect(xpForLevel(1), 40);
      expect(xpForLevel(2), 60);
      expect(xpForLevel(7), 160);
      expect(xpForLevel(50), 1020);
    });

    test('contoh PRD: L4→5 = 100, L9→10 = 200', () {
      expect(xpForLevel(4), 100);
      expect(xpForLevel(9), 200);
    });
  });

  group('totalXpForLevel', () {
    test('kumulatif', () {
      expect(totalXpForLevel(1), 0);
      expect(totalXpForLevel(2), 40);
      expect(totalXpForLevel(3), 100);
      expect(totalXpForLevel(4), 180);
    });

    test('konsisten dengan levelFromXp di setiap batas', () {
      for (var n = 1; n < 60; n++) {
        expect(levelFromXp(totalXpForLevel(n)).level, n);
        expect(levelFromXp(totalXpForLevel(n)).xpIntoLevel, 0);
      }
    });
  });

  group('levelFromXp', () {
    test('0 XP = level 1', () {
      expect(
        levelFromXp(0),
        const LevelInfo(level: 1, xpIntoLevel: 0, xpForNext: 40),
      );
    });

    test('tepat di batas dan satu di bawah', () {
      expect(levelFromXp(39).level, 1);
      expect(levelFromXp(40).level, 2);
      expect(levelFromXp(99).level, 2);
      expect(levelFromXp(100).level, 3);
    });

    test('contoh Profil 06: 70/140 XP ke level 7 (level 6)', () {
      final info = levelFromXp(totalXpForLevel(6) + 70);
      expect(info.level, 6);
      expect(info.xpIntoLevel, 70);
      expect(info.xpForNext, 140);
      expect(info.progress, closeTo(0.5, 1e-9));
    });

    test('XP negatif (data rusak) dianggap 0', () {
      expect(levelFromXp(-50).level, 1);
    });

    test('tanpa batas atas', () {
      expect(levelFromXp(1000000).level, greaterThan(100));
    });

    test('kesetaraan, hash, dan teks LevelInfo', () {
      expect(levelFromXp(45), levelFromXp(45));
      expect(levelFromXp(45).hashCode, levelFromXp(45).hashCode);
      expect(levelFromXp(45).toString(), contains('level: 2'));
    });

    test('levelsGained', () {
      expect(levelsGained(30, 45), 1);
      expect(levelsGained(30, 35), 0);
      expect(levelsGained(0, 100), 2);
    });
  });

  group('xpForRun (H2)', () {
    test('memakai xp_reward dari data', () {
      expect(xpForRun(missionXp: 20, isCapstone: false).total, 20);
      expect(xpForRun(missionXp: 25, isCapstone: false).total, 25);
    });

    test('nilai kosong memakai default: biasa 20, Puncak 60', () {
      expect(xpForRun(missionXp: null, isCapstone: false).base, 20);
      expect(xpForRun(missionXp: 0, isCapstone: true).base, 60);
    });

    test('bonus foto, refleksi, misi pertama hari itu', () {
      final xp = xpForRun(
        missionXp: 20,
        isCapstone: false,
        hasPhoto: true,
        hasReflection: true,
        isFirstOfDay: true,
      );
      expect(
        xp,
        const XpBreakdown(base: 20, photo: 5, reflection: 5, firstOfDay: 5),
      );
      expect(xp.total, 35);
    });

    test('replay tidak memberi XP sama sekali', () {
      final xp = xpForRun(
        missionXp: 20,
        isCapstone: false,
        hasPhoto: true,
        isFirstOfDay: true,
        isReplay: true,
      );
      expect(xp.total, 0);
    });

    test('kesetaraan dan hash', () {
      const a = XpBreakdown(base: 20, photo: 5);
      const b = XpBreakdown(base: 20, photo: 5);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a.toString(), contains('photo: 5'));
    });
  });
}
