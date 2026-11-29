import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/app_info.dart';
import '../../../core/l10n/tr.dart';
import '../../../core/theme/miro_tokens.dart';
import '../../../shared/widgets/charts/week_bars.dart';
import '../../../shared/widgets/miro_card.dart';
import '../../../shared/widgets/miro_chip.dart';
import '../../../shared/widgets/miro_progress.dart';

/// Statistik belum cukup data (HANDOFF 53): grafik bayangan bergembok,
/// alasan anonimitas, checklist 4 langkah.
class ClassStatsNotEnough extends StatelessWidget {
  const ClassStatsNotEnough({
    super.key,
    required this.done,
  });

  /// Sesi selesai (0 sampai 2).
  final int done;

  @override
  Widget build(BuildContext context) {
    final steps = [
      context.tr('statsEmpty.created'),
      context.tr('statsEmpty.first'),
      context.tr('statsEmpty.second'),
      context.tr('statsEmpty.third'),
    ];
    final progress = (done + 1).clamp(1, 4);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MiroCard(
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Opacity(
                opacity: 0.28,
                child: WeekBars(
                  minutes: [20, 35, 15, 40, 25, 10, 30],
                  todayIndex: -1,
                ),
              ),
              MiroPill(
                label: context.tr('statsEmpty.locked'),
                tone: MiroPillTone.navy,
                icon: PhosphorIcons.lock(PhosphorIconsStyle.bold),
              ),
            ],
          ),
        ),
        const SizedBox(height: MiroSpace.x5),
        Text(context.tr('statsEmpty.heading'), style: MiroText.h2),
        const SizedBox(height: 6),
        Text(
          context.tr('statsEmpty.body', args: {'mascot': kMascotName}),
          style: MiroText.body.copyWith(color: MiroColors.ink2),
        ),
        const SizedBox(height: MiroSpace.x5),
        MiroCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('statsEmpty.progress'),
                      style: MiroText.title,
                    ),
                  ),
                  Text(
                    context.tr('statsEmpty.count', args: {'n': progress}),
                    style: MiroText.label.copyWith(color: MiroColors.ink2),
                  ),
                ],
              ),
              const SizedBox(height: MiroSpace.x2),
              MiroProgressBar(
                value: progress / 4,
                color: MiroRole.teacher.base,
                height: 10,
              ),
              const SizedBox(height: MiroSpace.x3),
              for (final (i, label) in steps.indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(
                        i < progress
                            ? PhosphorIcons.checkCircle(PhosphorIconsStyle.fill)
                            : PhosphorIcons.circle(PhosphorIconsStyle.bold),
                        color: i < progress
                            ? MiroColors.green600
                            : MiroColors.navy300,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        label,
                        style: MiroText.bodyStrong.copyWith(
                          color: i < progress
                              ? MiroColors.ink
                              : MiroColors.navy500,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
