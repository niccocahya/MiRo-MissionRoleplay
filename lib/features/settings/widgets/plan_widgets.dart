import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/miro_tokens.dart';
import '../../../shared/widgets/mascot/mascot.dart';
import '../../../shared/widgets/miro_pressable.dart';
import '../../../shared/widgets/radio_card.dart';

/// Tile peran, baris manfaat, dan garis waktu uji coba (HANDOFF 38).
class PlanRoleTile extends StatelessWidget {
  const PlanRoleTile({
    super.key,
    required this.role,
    required this.open,
  });

  final MiroRole role;
  final bool open;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 56,
      height: 56,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            decoration: BoxDecoration(
              color: role.soft,
              borderRadius: BorderRadius.circular(MiroRadius.md),
              border: Border.all(
                color: open ? role.base : MiroColors.navy200,
                width: open ? 3 : 2,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Opacity(
              opacity: open ? 1 : 0.5,
              child: Image.asset(
                MascotPose.winFor(role).asset,
                fit: BoxFit.cover,
                alignment: const Alignment(0, -0.76),
              ),
            ),
          ),
          if (open)
            Positioned(
              right: -6,
              top: -6,
              child: Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  color: MiroColors.amber500,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  PhosphorIcons.lockOpen(PhosphorIconsStyle.bold),
                  size: 12,
                  color: MiroColors.navy900,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class PlanBenefit extends StatelessWidget {
  const PlanBenefit({
    super.key,
    required this.leading,
    required this.text,
  });

  final Widget leading;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(width: 64, child: Center(child: leading)),
          const SizedBox(width: MiroSpace.x3),
          Expanded(child: Text(text, style: MiroText.bodyStrong)),
        ],
      ),
    );
  }
}

class PlanTimeline extends StatelessWidget {
  const PlanTimeline({
    super.key,
    required this.steps,
  });

  final List<(String, String)> steps;

  static const _dots = [
    MiroColors.green600,
    MiroColors.amber500,
    MiroColors.coral500,
  ];

  /// Desain 38: tiga kolom sejajar, titik + garis di atas, tanggal dan
  /// keterangan di bawah.
  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, (label, what)) in steps.indexed)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: _dots[i % _dots.length],
                        shape: BoxShape.circle,
                      ),
                    ),
                    if (i < steps.length - 1)
                      const Expanded(
                        child: SizedBox(
                          height: 3,
                          child: ColoredBox(color: MiroColors.line),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: MiroSpace.x1),
                Text(
                  label,
                  style: MiroText.small.copyWith(fontWeight: FontWeight.w900),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Text(
                    what,
                    style: MiroText.small.copyWith(
                      color: MiroColors.ink3,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Kartu harga (38): dua berdampingan, terpilih = garis coral 3 + lip.
class PlanPriceCard extends StatelessWidget {
  const PlanPriceCard({
    super.key,
    required this.title,
    required this.price,
    required this.per,
    required this.note,
    required this.selected,
    required this.onTap,
    this.highlight = false,
  });

  final String title;
  final String price;
  final String per;
  final String note;
  final bool selected;
  final VoidCallback onTap;

  /// Catatan hijau ("Lebih hemat 36%").
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return MiroPressable(
      onTap: onTap,
      selected: selected,
      semanticsLabel: '$title, $price $per. $note',
      excludeChildSemantics: true,
      color: MiroColors.surface,
      lipColor: selected ? MiroColors.coral700 : MiroColors.line,
      lip: selected ? MiroLip.button : MiroLip.card,
      radius: MiroRadius.xl,
      border: Border.all(
        color: selected ? MiroColors.coral500 : MiroColors.line,
        width: selected ? 3 : 2,
      ),
      padding: const EdgeInsets.all(MiroSpace.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: MiroText.cardTitle)),
              RadioDot(selected: selected),
            ],
          ),
          const SizedBox(height: 6),
          Text(price, style: MiroText.h3),
          Text(
            per,
            style: MiroText.small.copyWith(
              color: MiroColors.ink2,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: MiroSpace.x1),
          Text(
            note,
            style: MiroText.small.copyWith(
              color: highlight ? MiroColors.green800 : MiroColors.ink3,
              fontWeight: highlight ? FontWeight.w800 : FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
