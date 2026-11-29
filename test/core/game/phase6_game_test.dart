import 'package:flutter_test/flutter_test.dart';
import 'package:miro_app/core/game/streak.dart';
import 'package:miro_app/core/game/week_summary.dart';
import 'package:miro_app/core/utils/miro_date.dart';
import 'package:miro_app/core/utils/text_clean.dart';

void main() {
  test('playSummary: menit bulan, batang minggu, hari terbaik, peran', () {
    final today = DateTime.utc(2026, 11, 27); // Jumat
    StreakActivity a(String k, DateTime at, int m, String role) =>
        StreakActivity(
          sessionKey: k,
          completedAt: at,
          minutes: m,
          roleId: role,
        );
    final s = playSummary(
      activities: [
        a('1', DateTime.utc(2026, 11, 24, 3), 30, 'chef'), // Selasa
        a('1', DateTime.utc(2026, 11, 24, 3), 30, 'chef'), // sesi sama
        a('2', DateTime.utc(2026, 11, 25, 3), 15, 'chef'), // Rabu
        a('3', DateTime.utc(2026, 11, 27, 3), 10, 'doctor'), // Jumat
        a('4', DateTime.utc(2026, 11, 2, 3), 20, 'artist'), // minggu lalu
        a('5', DateTime.utc(2026, 10, 30, 3), 50, 'artist'), // Oktober
      ],
      today: today,
      weekStart: MiroDate.weekStart(today),
      dayOf: MiroDate.dayOf,
    );
    expect(s.weekMinutes, [0, 30, 15, 0, 10, 0, 0]);
    expect(s.weekTotal, 55);
    expect(s.bestDay, 1);
    expect(s.topRole, 'chef');
    expect(s.monthMinutes, 75);
    expect(s.sessions, 5);
  });

  test('playSummary kosong', () {
    final s = playSummary(
      activities: const [],
      today: DateTime.utc(2026, 11, 27),
      weekStart: DateTime.utc(2026, 11, 23),
      dayOf: MiroDate.dayOf,
    );
    expect(s.bestDay, isNull);
    expect(s.topRole, isNull);
    expect(s.weekTotal, 0);
  });

  test('stripEmoji membuang emoji dari teks notifikasi lama', () {
    expect(stripEmoji('Misi Selesai! 🎉'), 'Misi Selesai!');
    expect(stripEmoji('Lencana Baru! 🏅'), 'Lencana Baru!');
    expect(stripEmoji('Sertifikat  ✨ Baru'), 'Sertifikat Baru');
    expect(stripEmoji('Tanpa emoji'), 'Tanpa emoji');
  });
}
