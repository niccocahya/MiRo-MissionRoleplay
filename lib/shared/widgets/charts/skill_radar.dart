import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/miro_tokens.dart';

/// Radar 5 keahlian (HANDOFF 20, DECISIONS F2): segi lima, 4 cincin grid
/// `navy100`, data sekarang terisi warna peran + garis `navy900`, pembanding
/// garis `navy300`. Pusat = 0.
class SkillRadar extends StatelessWidget {
  const SkillRadar({
    super.key,
    required this.labels,
    required this.now,
    required this.before,
    required this.fill,
    required this.semanticsLabel,
  });

  final List<String> labels;
  final List<int> now;
  final List<int> before;
  final Color fill;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    RadarDataSet set(List<int> v, Color f, Color line, double w, double r) =>
        RadarDataSet(
          dataEntries: [for (final x in v) RadarEntry(value: x.toDouble())],
          fillColor: f,
          borderColor: line,
          borderWidth: w,
          entryRadius: r,
        );
    final maxV = [...now, ...before, 4].reduce((a, b) => a > b ? a : b);
    return Semantics(
      label: semanticsLabel,
      excludeSemantics: true,
      child: SizedBox(
        height: 256,
        child: RadarChart(
          RadarChartData(
            radarShape: RadarShape.polygon,
            isMinValueAtCenter: true,
            tickCount: 4,
            ticksTextStyle:
                const TextStyle(color: Colors.transparent, fontSize: 1),
            radarBorderData:
                const BorderSide(color: MiroColors.navy100, width: 1.5),
            gridBorderData:
                const BorderSide(color: MiroColors.navy100, width: 1.5),
            tickBorderData: const BorderSide(color: MiroColors.navy100),
            titlePositionPercentageOffset: 0.18,
            titleTextStyle: MiroText.small.copyWith(
              color: MiroColors.navy700,
              fontWeight: FontWeight.w900,
            ),
            getTitle: (i, _) => RadarChartTitle(text: labels[i]),
            dataSets: [
              // Penentu skala: 0 di pusat, maksimum di tepi (tak terlihat).
              set(
                [for (final _ in now) 0],
                Colors.transparent,
                Colors.transparent,
                0,
                0,
              ),
              set(
                [for (final _ in now) maxV],
                Colors.transparent,
                Colors.transparent,
                0,
                0,
              ),
              set(before, Colors.transparent, MiroColors.navy300, 2, 0),
              set(now, fill.withValues(alpha: 0.25), MiroColors.navy900, 2.5,
                  4,),
            ],
          ),
        ),
      ),
    );
  }
}
