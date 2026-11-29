import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/game/streak.dart';
import '../../core/l10n/tr.dart';
import '../../core/theme/miro_tokens.dart';
import '../icons/game_icons.dart';
import '../widgets/miro_button.dart';
import '../widgets/miro_card.dart';
import '../widgets/miro_feedback.dart';
import '../widgets/miro_icon_button.dart';
import '../widgets/miro_sheet.dart';
import '../widgets/motion/miro_motion.dart';
import 'streak_calendar_grid.dart';

/// Data kalender streak (11).
class StreakCalendarData {
  const StreakCalendarData({
    required this.count,
    required this.record,
    required this.freezes,
    required this.today,
    required this.minutesLeft,
    required this.statusOf,
  });

  final int count;
  final int record;
  final int freezes;

  /// Hari ini (UTC tengah malam, zona Jakarta).
  final DateTime today;
  final int minutesLeft;
  final DayStatus Function(DateTime day) statusOf;
}

/// Bottom sheet kalender streak (HANDOFF 11), dibuka dari kartu streak.
Future<void> showStreakCalendarSheet(
  BuildContext context, {
  required StreakCalendarData data,
  required VoidCallback onPlay,
}) =>
    showMiroSheet<void>(
      context,
      child: StreakCalendarSheet(data: data, onPlay: onPlay),
    );

class StreakCalendarSheet extends StatefulWidget {
  const StreakCalendarSheet({
    super.key,
    required this.data,
    required this.onPlay,
  });

  final StreakCalendarData data;
  final VoidCallback onPlay;

  @override
  State<StreakCalendarSheet> createState() => _StreakCalendarSheetState();
}

class _StreakCalendarSheetState extends State<StreakCalendarSheet> {
  late DateTime _month =
      DateTime.utc(widget.data.today.year, widget.data.today.month);

  void _shift(int delta) => setState(
        () => _month = DateTime.utc(_month.year, _month.month + delta),
      );

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final gap = d.record - d.count;
    final months = context.tr('date.months').split(',');
    final isCurrent =
        _month.year == d.today.year && _month.month == d.today.month;
    return MiroSheet(
      footer: MiroButton(
        label: d.minutesLeft > 0
            ? context.tr('streak.playMore', args: {'n': d.minutesLeft})
            : context.tr('streak.playAgain'),
        onPressed: () {
          Navigator.of(context).pop();
          widget.onPlay();
        },
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Desain 11: kristal, angka, dan tombol tutup dalam satu baris.
          Row(
            children: [
              MiroFloat(
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: MiroColors.sky50,
                    borderRadius: BorderRadius.circular(MiroRadius.lg),
                  ),
                  alignment: Alignment.center,
                  child:
                      const StreakCrystal(size: 34, state: CrystalState.hero),
                ),
              ),
              const SizedBox(width: MiroSpace.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: '${d.count} ', style: MiroText.h1),
                          TextSpan(
                            text: context.tr('home.streakDays'),
                            style: MiroText.title
                                .copyWith(color: MiroColors.sky700),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      gap > 0
                          ? context.tr(
                              'streak.recordGap',
                              args: {'n': gap, 'record': d.record},
                            )
                          : context.tr('streak.recordNow'),
                      style: MiroText.label.copyWith(
                        color: MiroColors.ink2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              MiroIconButton(
                icon: PhosphorIcons.x(PhosphorIconsStyle.bold),
                label: context.tr('common.close'),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: MiroSpace.x4),
          MiroCard(
            lip: 0,
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: context.tr('streak.prevMonth'),
                      iconSize: 18,
                      icon: Icon(
                        PhosphorIcons.caretLeft(PhosphorIconsStyle.bold),
                      ),
                      onPressed: () => _shift(-1),
                    ),
                    Expanded(
                      child: Text(
                        '${months[_month.month - 1]} ${_month.year}',
                        textAlign: TextAlign.center,
                        style: MiroText.cardTitle,
                      ),
                    ),
                    IconButton(
                      tooltip: context.tr('streak.nextMonth'),
                      iconSize: 18,
                      icon: Icon(
                        PhosphorIcons.caretRight(PhosphorIconsStyle.bold),
                      ),
                      onPressed: isCurrent ? null : () => _shift(1),
                    ),
                  ],
                ),
                StreakMonthGrid(month: _month, data: d),
                const SizedBox(height: MiroSpace.x3),
                const StreakLegend(),
              ],
            ),
          ),
          const SizedBox(height: MiroSpace.x4),
          MiroBanner(
            tone: MiroBannerTone.sky,
            icon: PhosphorIcons.snowflake(PhosphorIconsStyle.bold),
            title: d.freezes > 0
                ? context.tr('streak.freezes', args: {'n': d.freezes})
                : context.tr('streak.noFreezes'),
            message: context.tr('streak.freezeInfo'),
          ),
        ],
      ),
    );
  }
}
