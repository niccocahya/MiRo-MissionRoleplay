import 'package:flutter/material.dart';

import '../../../core/game/streak.dart';
import '../../../core/l10n/tr.dart';
import '../../../core/theme/miro_tokens.dart';
import '../../icons/game_icons.dart';
import '../mascot/mascot.dart';
import '../miro_card.dart';
import '../miro_progress.dart';

/// Baris 7 hari Senin sampai Minggu (DESIGN_SYSTEM §7.12 baris 2): kristal
/// 24 + huruf hari. Hari ini = cincin progres coral.
class CrystalWeek extends StatelessWidget {
  const CrystalWeek({
    super.key,
    required this.week,
    this.todayProgress = 0,
    this.empty = false,
  });

  final List<DayStatus> week;

  /// 0 sampai 1, isi cincin hari ini.
  final double todayProgress;

  /// Pengguna baru (48): semua kristal redup, hari ini hanya hurufnya coral.
  final bool empty;

  @override
  Widget build(BuildContext context) {
    final letters = context.tr('date.daysShort').split('');
    return ExcludeSemantics(
      child: Row(
        children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: Column(
                children: [
                  SizedBox(
                    width: 26,
                    height: 26,
                    child: Center(child: _crystal(week[i])),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    i < letters.length ? letters[i] : '',
                    style: MiroText.small.copyWith(
                      fontWeight: FontWeight.w900,
                      color: _letterColor(week[i]),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _crystal(DayStatus s) {
    if (empty) return const StreakCrystal(state: CrystalState.future);
    return switch (s) {
      DayStatus.done => const StreakCrystal(),
      DayStatus.freeze => const SnowflakeIcon(size: 22),
      DayStatus.today => SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            value: todayProgress.clamp(0.0, 1.0),
            strokeWidth: 3.5,
            color: MiroColors.coral500,
            backgroundColor: MiroColors.navy700,
          ),
        ),
      DayStatus.missed => const StreakCrystal(state: CrystalState.missed),
      DayStatus.future => const StreakCrystal(state: CrystalState.future),
    };
  }

  Color _letterColor(DayStatus s) {
    if (s == DayStatus.today) return MiroColors.coral300;
    if (empty || s == DayStatus.future) return MiroColors.navy500;
    if (s == DayStatus.missed) return MiroColors.navy400;
    return MiroColors.white;
  }
}

/// Kartu streak + target hari ini (02, DESIGN_SYSTEM §7.12). Ketuk = sheet
/// kalender streak (11).
class StreakCard extends StatelessWidget {
  const StreakCard({
    super.key,
    required this.streak,
    required this.record,
    required this.onTap,
    this.who,
    this.todayMissions = 0,
  });

  final StreakState streak;
  final int record;
  final VoidCallback onTap;

  /// Sapaan ("Bunda"), `null` = kalimat tanpa sapaan.
  final String? who;

  /// Misi selesai hari ini; 0 = hanya menit.
  final int todayMissions;

  @override
  Widget build(BuildContext context) {
    final s = streak;
    final cheer = who == null || who!.isEmpty
        ? context.tr('home.keepGoingPlain')
        : context.tr('home.keepGoing', args: {'who': who});
    final right = s.todayMet
        ? context.tr('home.goalMet')
        : context.tr(
            'home.minutesToNext',
            args: {'left': s.minutesLeft, 'next': s.countIfTodayMet},
          );
    final today = todayMissions > 0
        ? context.tr(
            'home.todayMissions',
            args: {'n': todayMissions, 'done': s.todayMinutes, 'goal': s.goal},
          )
        : context.tr(
            'home.todayProgress',
            args: {'done': s.todayMinutes, 'goal': s.goal},
          );
    return MiroCard(
      variant: MiroCardVariant.navy,
      radius: MiroRadius.xxl,
      lip: MiroLip.hero,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      onTap: onTap,
      semanticsLabel:
          '${s.count} ${context.tr('home.streakDays')}. $today. $right',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: MiroColors.navy700,
                    borderRadius: BorderRadius.circular(MiroRadius.lg),
                  ),
                  alignment: Alignment.center,
                  child:
                      const StreakCrystal(size: 38, state: CrystalState.hero),
                ),
                const SizedBox(width: MiroSpace.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.end,
                        spacing: 8,
                        children: [
                          Text(
                            '${s.count}',
                            style: MiroText.display.copyWith(
                              fontSize: 32,
                              height: 1.1,
                              color: MiroColors.white,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Text(
                              context.tr('home.streakDays'),
                              style: MiroText.title.copyWith(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                color: MiroColors.sky300,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        cheer,
                        style: MiroText.label.copyWith(
                          color: MiroColors.sky200,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                if (record > 0)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: MiroColors.navy700,
                      borderRadius: BorderRadius.circular(MiroRadius.pill),
                    ),
                    child: Text(
                      context.tr('home.record', args: {'n': record}),
                      style: MiroText.label.copyWith(
                        color: MiroColors.sky200,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: MiroSpace.x4),
            CrystalWeek(
              week: s.week,
              todayProgress: s.goal == 0 ? 0 : s.todayMinutes / s.goal,
            ),
            const SizedBox(height: MiroSpace.x3),
            Container(height: 2, color: MiroColors.navy700),
            const SizedBox(height: MiroSpace.x3),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              runSpacing: 4,
              spacing: 8,
              children: [
                Text(
                  today,
                  style: MiroText.label.copyWith(
                    color: MiroColors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  right,
                  style: MiroText.label.copyWith(
                    fontWeight: FontWeight.w900,
                    color:
                        s.todayMet ? MiroColors.green200 : MiroColors.coral300,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            MiroProgressBar(
              value: s.goal == 0 ? 0 : s.todayMinutes / s.goal,
              color: s.todayMet ? MiroColors.green500 : MiroColors.coral500,
              track: MiroColors.navy700,
              height: 10,
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu sapaan pengguna baru (48): menggantikan kartu streak sampai misi
/// pertama selesai.
class NewUserStreakCard extends StatelessWidget {
  const NewUserStreakCard({
    super.key,
    required this.childName,
    required this.week,
    this.onTap,
  });

  final String childName;
  final List<DayStatus> week;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return MiroCard(
      variant: MiroCardVariant.navy,
      radius: MiroRadius.xxl,
      lip: MiroLip.hero,
      padding: const EdgeInsets.fromLTRB(16, 16, 12, 18),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('home.newTitle', args: {'name': childName}),
                      style: MiroText.h3.copyWith(color: MiroColors.white),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      context.tr('home.newBody'),
                      style: MiroText.bodyStrong
                          .copyWith(color: MiroColors.sky200),
                    ),
                  ],
                ),
              ),
              const MascotImage(
                pose: MascotPose.wave,
                height: 96,
                width: 72,
                float: true,
              ),
            ],
          ),
          const SizedBox(height: MiroSpace.x2),
          CrystalWeek(week: week, empty: true),
        ],
      ),
    );
  }
}
