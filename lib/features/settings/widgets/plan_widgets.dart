import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/miro_tokens.dart';
import '../../../shared/widgets/mascot/mascot.dart';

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

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (i, (label, what)) in steps.indexed)
          Row(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: i == 0 ? MiroColors.green500 : MiroColors.navy200,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: MiroSpace.x3),
              SizedBox(
                width: 110,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(label, style: MiroText.title),
                ),
              ),
              Expanded(
                child: Text(
                  what,
                  style: MiroText.label.copyWith(color: MiroColors.ink2),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
