import 'package:flutter/material.dart';

import '../../../core/theme/miro_tokens.dart';

/// Tile statistik perayaan (HANDOFF 5): bingkai berwarna 3 px, label di
/// atas, isi putih 52 px, lip warna gelap.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.color,
    required this.lipColor,
    required this.child,
    this.semanticsLabel,
  });

  final String label;
  final Color color;
  final Color lipColor;
  final Widget child;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticsLabel,
      container: true,
      excludeSemantics: semanticsLabel != null,
      child: Container(
        padding: const EdgeInsets.only(bottom: MiroLip.button),
        decoration: BoxDecoration(
          color: lipColor,
          borderRadius: BorderRadius.circular(MiroRadius.lg),
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(3, 6, 3, 3),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(MiroRadius.lg),
          ),
          child: Column(
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MiroText.label.copyWith(
                  color: MiroColors.navy900,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                constraints: const BoxConstraints(minHeight: 52),
                width: double.infinity,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                decoration: BoxDecoration(
                  color: MiroColors.white,
                  borderRadius: BorderRadius.circular(MiroRadius.md),
                ),
                child: FittedBox(fit: BoxFit.scaleDown, child: child),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
