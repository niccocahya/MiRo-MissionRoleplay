import 'package:flutter/material.dart';

import '../../../core/l10n/tr.dart';
import '../../../core/theme/miro_tokens.dart';
import '../../../shared/widgets/dashed.dart';
import '../../../shared/widgets/mascot/mascot.dart';
import '../../../shared/widgets/miro_card.dart';
import '../../../shared/widgets/moment_image.dart';
import '../../../shared/widgets/motion/miro_motion.dart';

enum CollageStyle { cheerful, grid, album }

/// Kanvas kolase (HANDOFF 35) yang diekspor ke PNG. Polaroid miring −5°
/// sampai 5° pada gaya Ceria; bulan dengan kurang dari 3 momen mendapat slot
/// kosong "Abadikan momen berikutnya".
class CollageCanvas extends StatelessWidget {
  const CollageCanvas({
    super.key,
    required this.style,
    required this.heading,
    required this.names,
    required this.items,
    required this.footer,
    this.showEmpty = true,
  });

  final CollageStyle style;
  final String heading;
  final String names;

  /// (url foto, judul misi), maksimal 6.
  final List<(String, String)> items;
  final String footer;

  /// `false` = tanpa slot kosong (kolase satu misi).
  final bool showEmpty;

  static const _tilt = [-0.06, 0.04, -0.03, 0.05, -0.02, 0.07];

  @override
  Widget build(BuildContext context) {
    final cols = style == CollageStyle.album ? 2 : 3;
    final min = style == CollageStyle.album ? 2 : 3;
    final slots = !showEmpty
        ? items.length
        : items.length < min
            ? min
            : ((items.length + cols - 1) ~/ cols) * cols;
    return MiroCard(
      variant: MiroCardVariant.cream,
      radius: MiroRadius.xxl,
      lip: MiroLip.hero,
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(heading, style: MiroText.h3),
                      Text(
                        names,
                        style:
                            MiroText.label.copyWith(color: MiroColors.amber800),
                      ),
                    ],
                  ),
                ),
              ),
              const MascotImage(pose: MascotPose.wave, height: 62, width: 54),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, c) {
              final w = (c.maxWidth - (cols - 1) * 8) / cols;
              return Wrap(
                spacing: 8,
                runSpacing: 10,
                children: [
                  for (var i = 0; i < slots; i++)
                    SizedBox(
                      width: w,
                      height: w * _kPolaroidRatio,
                      child: i < items.length
                          ? MiroPopIn(
                              index: i,
                              stagger: MiroMotion.stagger,
                              child: Transform.rotate(
                                angle: style == CollageStyle.cheerful
                                    ? _tilt[i % _tilt.length]
                                    : 0,
                                child: _Polaroid(
                                  url: items[i].$1,
                                  title: items[i].$2,
                                ),
                              ),
                            )
                          : DashedBorder(
                              color: MiroColors.amber500,
                              radius: MiroRadius.md,
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Text(
                                    context.tr('collage.emptySlot'),
                                    textAlign: TextAlign.center,
                                    style: MiroText.small.copyWith(
                                      color: MiroColors.amber800,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: MiroSpace.x3),
          Row(
            children: [
              Expanded(
                child: Text(
                  footer,
                  style: MiroText.small.copyWith(
                    color: MiroColors.amber800,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: MiroSpace.x2),
              Text(
                context.tr('collage.madeWith'),
                style: MiroText.small.copyWith(
                  color: MiroColors.amber800,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Tinggi polaroid terhadap lebarnya (desain 35: lebar 102, foto 92, judul).
const _kPolaroidRatio = 1.23;

class _Polaroid extends StatelessWidget {
  const _Polaroid({required this.url, required this.title});

  final String url;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
      decoration: BoxDecoration(
        color: MiroColors.white,
        borderRadius: BorderRadius.circular(MiroRadius.sm),
        boxShadow: [
          BoxShadow(
            color: MiroColors.ink.withValues(alpha: .12),
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(MiroRadius.xs),
              child: SizedBox.expand(
                child: MomentImage(url: url, cacheWidth: 360),
              ),
            ),
          ),
          const SizedBox(height: MiroSpace.x1),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: MiroText.small.copyWith(
              fontSize: 11,
              color: MiroColors.ink,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
