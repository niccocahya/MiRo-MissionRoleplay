import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/game/streak.dart';
import '../../core/l10n/tr.dart';
import '../../core/theme/miro_tokens.dart';
import '../icons/game_icons.dart';
import '../widgets/miro_button.dart';
import '../widgets/miro_feedback.dart';
import '../widgets/miro_icon_button.dart';
import '../widgets/miro_sheet.dart';
import '../widgets/motion/miro_motion.dart';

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
      showClose: true,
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
          Row(
            children: [
              MiroFloat(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: MiroColors.navy900,
                    borderRadius: BorderRadius.circular(MiroRadius.lg),
                  ),
                  alignment: Alignment.center,
                  child:
                      const StreakCrystal(size: 42, state: CrystalState.hero),
                ),
              ),
              const SizedBox(width: MiroSpace.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${d.count} ${context.tr('home.streakDays')}',
                      style: MiroText.h2,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      gap > 0
                          ? context.tr(
                              'streak.recordGap',
                              args: {'n': gap, 'record': d.record},
                            )
                          : context.tr('streak.recordNow'),
                      style: MiroText.body.copyWith(color: MiroColors.ink2),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: MiroSpace.x5),
          Row(
            children: [
              MiroIconButton(
                icon: PhosphorIcons.caretLeft(PhosphorIconsStyle.bold),
                label: context.tr('streak.prevMonth'),
                onPressed: () => _shift(-1),
              ),
              Expanded(
                child: Text(
                  '${months[_month.month - 1]} ${_month.year}',
                  textAlign: TextAlign.center,
                  style: MiroText.h3,
                ),
              ),
              MiroIconButton(
                icon: PhosphorIcons.caretRight(PhosphorIconsStyle.bold),
                label: context.tr('streak.nextMonth'),
                onPressed: isCurrent ? null : () => _shift(1),
              ),
            ],
          ),
          const SizedBox(height: MiroSpace.x3),
          _MonthGrid(month: _month, data: d),
          const SizedBox(height: MiroSpace.x3),
          const _Legend(),
          const SizedBox(height: MiroSpace.x4),
          MiroBanner(
            tone: MiroBannerTone.info,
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

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({required this.month, required this.data});

  final DateTime month;
  final StreakCalendarData data;

  @override
  Widget build(BuildContext context) {
    final letters = context.tr('date.daysShort').split('');
    final first = DateTime.utc(month.year, month.month);
    final days = DateTime.utc(month.year, month.month + 1, 0).day;
    final lead = first.weekday - 1;
    final cells = <Widget>[
      for (final l in letters)
        Center(
          child: Text(
            l,
            style: MiroText.small.copyWith(
              fontWeight: FontWeight.w900,
              color: MiroColors.navy500,
            ),
          ),
        ),
      for (var i = 0; i < lead; i++) const SizedBox.shrink(),
      for (var day = 1; day <= days; day++)
        _DayCell(
          day: day,
          status: data.statusOf(DateTime.utc(month.year, month.month, day)),
        ),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final w = (c.maxWidth - 6 * 6) / 7;
        return Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final cell in cells)
              SizedBox(width: w, height: w.clamp(0, 44), child: cell),
          ],
        );
      },
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, required this.status});

  final int day;
  final DayStatus status;

  @override
  Widget build(BuildContext context) {
    final text = MiroText.label.copyWith(fontWeight: FontWeight.w900);
    return switch (status) {
      DayStatus.done => Container(
          decoration: BoxDecoration(
            color: MiroColors.sky700,
            borderRadius: BorderRadius.circular(MiroRadius.md),
          ),
          padding: const EdgeInsets.only(bottom: MiroLip.iconButton),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: MiroColors.sky500,
              borderRadius: BorderRadius.circular(MiroRadius.md),
            ),
            child: Text('$day', style: text.copyWith(color: MiroColors.white)),
          ),
        ),
      DayStatus.today => Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: MiroColors.white,
            borderRadius: BorderRadius.circular(MiroRadius.md),
            border: Border.all(color: MiroColors.coral500, width: 3),
          ),
          child: Text('$day', style: text),
        ),
      DayStatus.freeze => Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: MiroColors.sky50,
            borderRadius: BorderRadius.circular(MiroRadius.md),
          ),
          child: const SnowflakeIcon(size: 18),
        ),
      DayStatus.missed => Center(
          child: Text('$day', style: text.copyWith(color: MiroColors.navy500)),
        ),
      DayStatus.future => Center(
          child: Text('$day', style: text.copyWith(color: MiroColors.navy300)),
        ),
    };
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    Widget item(Widget mark, String label) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            mark,
            const SizedBox(width: 6),
            Text(label, style: MiroText.caption),
          ],
        );
    Widget box(Color c, {Border? border}) => Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: c,
            border: border,
            borderRadius: BorderRadius.circular(4),
          ),
        );
    return Wrap(
      spacing: MiroSpace.x4,
      runSpacing: MiroSpace.x2,
      children: [
        item(box(MiroColors.sky500), context.tr('streak.legendDone')),
        item(
          box(
            MiroColors.white,
            border: Border.all(color: MiroColors.coral500, width: 2),
          ),
          context.tr('streak.legendToday'),
        ),
        item(const SnowflakeIcon(size: 14), context.tr('streak.legendFreeze')),
      ],
    );
  }
}
