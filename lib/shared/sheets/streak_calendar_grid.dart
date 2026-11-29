import 'package:flutter/material.dart';

import '../../core/l10n/tr.dart';
import '../../core/theme/miro_tokens.dart';
import '../../core/game/streak.dart';
import '../icons/game_icons.dart';
import 'streak_calendar_sheet.dart';

/// Kisi bulan dan keterangan warna kalender streak (11).
class StreakMonthGrid extends StatelessWidget {
  const StreakMonthGrid({super.key, required this.month, required this.data});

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

class StreakLegend extends StatelessWidget {
  const StreakLegend({super.key});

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
