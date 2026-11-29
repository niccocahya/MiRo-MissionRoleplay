import 'package:flutter_test/flutter_test.dart';
import 'package:miro_app/core/game/streak.dart';
import 'package:miro_app/core/utils/miro_date.dart';

DateTime d(int month, int day) => DateTime.utc(2026, month, day);

void main() {
  group('MiroDate (Asia/Jakarta)', () {
    test('pergantian hari mengikuti UTC+7, bukan zona perangkat', () {
      // 23.30 WIB 27 Nov = 16.30 UTC 27 Nov.
      expect(MiroDate.dayOf(DateTime.utc(2026, 11, 27, 16, 30)), d(11, 27));
      // 00.10 WIB 28 Nov = 17.10 UTC 27 Nov.
      expect(MiroDate.dayOf(DateTime.utc(2026, 11, 27, 17, 10)), d(11, 28));
    });

    test('tengah malam tepat masuk hari baru', () {
      expect(MiroDate.dayOf(DateTime.utc(2026, 11, 27, 17)), d(11, 28));
      expect(MiroDate.dayOf(DateTime.utc(2026, 11, 27, 16, 59, 59)), d(11, 27));
    });

    test('previous, daysBetween, weekStart (Senin)', () {
      expect(MiroDate.previous(d(12, 1)), d(11, 30));
      expect(MiroDate.daysBetween(d(11, 27), d(12, 2)), 5);
      // 27 Nov 2026 = Jumat → Senin 23 Nov.
      expect(MiroDate.weekStart(d(11, 27)), d(11, 23));
    });
  });

  group('minutesByDay', () {
    test('sesi yang sama (2 anak) dihitung sekali', () {
      final m = minutesByDay([
        StreakActivity(
          sessionKey: 'run1',
          completedAt: DateTime.utc(2026, 11, 27, 3),
          minutes: 15,
        ),
        StreakActivity(
          sessionKey: 'run1',
          completedAt: DateTime.utc(2026, 11, 27, 3),
          minutes: 15,
        ),
        StreakActivity(
          sessionKey: 'run2',
          completedAt: DateTime.utc(2026, 11, 27, 5),
          minutes: 10,
        ),
      ]);
      expect(m[d(11, 27)], 25);
    });

    test('menit negatif diabaikan', () {
      final m = minutesByDay([
        StreakActivity(
          sessionKey: 'x',
          completedAt: DateTime.utc(2026, 11, 27),
          minutes: -5,
        ),
      ]);
      expect(m[d(11, 27)], 0);
    });
  });

  group('computeStreak', () {
    test('hari pertama: target tercapai hari ini = 1', () {
      final s = computeStreak(
        minutesByDay: {d(11, 27): 15},
        goal: 15,
        today: d(11, 27),
      );
      expect(s.count, 1);
      expect(s.todayMet, isTrue);
      expect(s.minutesLeft, 0);
      expect(s.countIfTodayMet, 1);
    });

    test('lanjut: streak tetap hidup sampai hari ini berakhir', () {
      final s = computeStreak(
        minutesByDay: {d(11, 25): 15, d(11, 26): 20, d(11, 27): 10},
        goal: 15,
        today: d(11, 27),
      );
      expect(s.count, 2); // hari ini belum tercapai
      expect(s.minutesLeft, 5);
      expect(s.countIfTodayMet, 3); // "5 menit lagi jadi 3"
      expect(s.brokenOn, isNull);
    });

    test('terlewat dengan pembeku: tidak putus, tidak menambah', () {
      final s = computeStreak(
        minutesByDay: {d(11, 24): 15, d(11, 26): 15},
        goal: 15,
        today: d(11, 27),
        frozenDays: {d(11, 25)},
      );
      expect(s.count, 2);
      expect(s.brokenOn, isNull);
    });

    test('terlewat tanpa pembeku: putus, brokenOn = kemarin', () {
      final s = computeStreak(
        minutesByDay: {d(11, 24): 15, d(11, 25): 15},
        goal: 15,
        today: d(11, 27),
      );
      expect(s.count, 0);
      expect(s.brokenOn, d(11, 26));
    });

    test('putus lebih lama: layar 45 tidak muncul lagi', () {
      final s = computeStreak(
        minutesByDay: {d(11, 20): 15},
        goal: 15,
        today: d(11, 27),
      );
      expect(s.count, 0);
      expect(s.brokenOn, isNull);
    });

    test('dipulihkan dengan ikan dihitung tercapai', () {
      final s = computeStreak(
        minutesByDay: {d(11, 25): 15},
        goal: 15,
        today: d(11, 27),
        restoredDays: {d(11, 26)},
      );
      expect(s.count, 2);
    });

    test('baris 7 hari Senin sampai Minggu', () {
      final s = computeStreak(
        minutesByDay: {d(11, 23): 15, d(11, 24): 15, d(11, 26): 15},
        goal: 15,
        today: d(11, 27), // Jumat
        frozenDays: {d(11, 25)},
      );
      expect(s.week, [
        DayStatus.done, // Sen
        DayStatus.done, // Sel
        DayStatus.freeze, // Rab
        DayStatus.done, // Kam
        DayStatus.today, // Jum
        DayStatus.future,
        DayStatus.future,
      ]);
    });

    test('target 0 atau negatif dianggap 1 menit', () {
      final s = computeStreak(
        minutesByDay: {d(11, 27): 1},
        goal: 0,
        today: d(11, 27),
      );
      expect(s.goal, 1);
      expect(s.todayMet, isTrue);
    });

    test('tanpa data sama sekali', () {
      final s =
          computeStreak(minutesByDay: const {}, goal: 15, today: d(11, 27));
      expect(s.count, 0);
      expect(s.week[4], DayStatus.today);
    });
  });

  group('freezesToApply', () {
    test('satu hari terlewat, satu pembeku', () {
      expect(
        freezesToApply(
          minutesByDay: {d(11, 25): 15},
          goal: 15,
          today: d(11, 27),
          freezesAvailable: 1,
        ),
        [d(11, 26)],
      );
    });

    test('lebih banyak hari terlewat daripada pembeku: tidak dipakai', () {
      expect(
        freezesToApply(
          minutesByDay: {d(11, 23): 15},
          goal: 15,
          today: d(11, 27),
          freezesAvailable: 2,
        ),
        isEmpty,
      );
    });

    test('dua hari terlewat, dua pembeku, urut dari yang terlama', () {
      expect(
        freezesToApply(
          minutesByDay: {d(11, 24): 15},
          goal: 15,
          today: d(11, 27),
          freezesAvailable: 2,
        ),
        [d(11, 25), d(11, 26)],
      );
    });

    test('tidak ada pembeku, tidak ada streak, atau tidak ada yang terlewat',
        () {
      expect(
        freezesToApply(
          minutesByDay: {d(11, 25): 15},
          goal: 15,
          today: d(11, 27),
          freezesAvailable: 0,
        ),
        isEmpty,
      );
      expect(
        freezesToApply(
          minutesByDay: const {},
          goal: 15,
          today: d(11, 27),
          freezesAvailable: 2,
        ),
        isEmpty,
      );
      expect(
        freezesToApply(
          minutesByDay: {d(11, 26): 15},
          goal: 15,
          today: d(11, 27),
          freezesAvailable: 2,
        ),
        isEmpty,
      );
    });

    test('hari yang sudah dibekukan tidak dihitung lagi', () {
      expect(
        freezesToApply(
          minutesByDay: {d(11, 24): 15},
          goal: 15,
          today: d(11, 27),
          freezesAvailable: 1,
          alreadyFrozen: {d(11, 25)},
        ),
        [d(11, 26)],
      );
    });
  });

  group('canRestoreStreak / canBuyFreeze', () {
    test('hanya pada hari setelah putus (≤ 24 jam)', () {
      expect(
        canRestoreStreak(brokenOn: d(11, 26), today: d(11, 27), fish: 200),
        isTrue,
      );
      expect(
        canRestoreStreak(brokenOn: d(11, 25), today: d(11, 27), fish: 500),
        isFalse,
      );
    });

    test('ikan cukup atau kurang', () {
      expect(
        canRestoreStreak(brokenOn: d(11, 26), today: d(11, 27), fish: 199),
        isFalse,
      );
      expect(canBuyFreeze(fish: 100, owned: 1), isTrue);
      expect(canBuyFreeze(fish: 99, owned: 0), isFalse);
      expect(canBuyFreeze(fish: 500, owned: 2), isFalse); // maksimal 2
    });
  });
}
