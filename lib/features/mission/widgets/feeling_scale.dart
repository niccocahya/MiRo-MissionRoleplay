import 'package:flutter/material.dart';

import '../../../core/l10n/tr.dart';
import '../../../core/theme/miro_tokens.dart';
import '../../../shared/icons/feeling_face.dart';

/// Lima wajah pinguin (HANDOFF 8): `role=radio`. Terpilih = latar amber,
/// border coral, skala 1.08; lainnya pudar.
class FeelingScale extends StatelessWidget {
  const FeelingScale({
    super.key,
    required this.value,
    required this.onChanged,
    this.size = 48,
    this.label,
    this.expand = true,
  });

  final int? value;
  final ValueChanged<int> onChanged;
  final double size;

  /// Nama grup untuk pembaca layar ("Perasaan Rafi").
  final String? label;

  /// `false` = selebar isinya saja (baris per anak).
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final box = size + 8;
    return Semantics(
      label: label,
      container: true,
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var level = 1; level <= 5; level++)
            _Face(
              level: level,
              size: size,
              box: box,
              selected: value == level,
              dim: value != null && value != level,
              onTap: () => onChanged(level),
            ),
        ],
      ),
    );
  }
}

class _Face extends StatelessWidget {
  const _Face({
    required this.level,
    required this.size,
    required this.box,
    required this.selected,
    required this.dim,
    required this.onTap,
  });

  final int level;
  final double size;
  final double box;
  final bool selected;
  final bool dim;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: context.tr('feeling.$level'),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: box < MiroSize.touch ? MiroSize.touch : box,
          height: box < MiroSize.touch ? MiroSize.touch : box,
          child: Center(
            child: AnimatedScale(
              scale: selected ? 1.08 : 1,
              duration: MiroMotion.fast,
              child: AnimatedOpacity(
                opacity: dim ? 0.55 : 1,
                duration: MiroMotion.fast,
                child: Container(
                  width: box,
                  height: box,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? MiroColors.amber100 : MiroColors.surface,
                    borderRadius: BorderRadius.circular(MiroRadius.lg),
                    border: Border.all(
                      color: selected ? MiroColors.coral500 : MiroColors.line,
                      width: 2,
                    ),
                  ),
                  child: FeelingFace(level: level, size: size),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
