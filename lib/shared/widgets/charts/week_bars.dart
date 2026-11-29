import 'package:flutter/material.dart';

import '../../../core/l10n/tr.dart';
import '../../../core/theme/miro_tokens.dart';

/// Batang menit main Senin sampai Minggu (Profil 06). Hari ini coral, hari
/// tanpa main berupa garis tipis.
class WeekBars extends StatelessWidget {
  const WeekBars({
    super.key,
    required this.minutes,
    required this.todayIndex,
    this.height = 64,
  });

  final List<int> minutes;
  final int todayIndex;
  final double height;

  @override
  Widget build(BuildContext context) {
    final letters = context.tr('date.daysShort').split('');
    final maxV = minutes.fold<int>(1, (a, b) => a > b ? a : b);
    return ExcludeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 22,
                    height: minutes[i] == 0
                        ? 6
                        : (height * minutes[i] / maxV).clamp(14, height),
                    decoration: BoxDecoration(
                      color: minutes[i] == 0
                          ? MiroColors.navy100
                          : i == todayIndex
                              ? MiroColors.coral500
                              : MiroColors.sky500,
                      borderRadius: BorderRadius.circular(MiroRadius.sm),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    i < letters.length ? letters[i] : '',
                    style: MiroText.label.copyWith(
                      color: i == todayIndex
                          ? MiroColors.coral700
                          : MiroColors.navy500,
                      fontWeight: i == todayIndex
                          ? FontWeight.w900
                          : FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
