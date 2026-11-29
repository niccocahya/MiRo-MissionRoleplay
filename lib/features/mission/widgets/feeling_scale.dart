import 'package:flutter/material.dart';

import '../../../core/l10n/tr.dart';
import '../../../core/theme/miro_tokens.dart';
import '../../../shared/icons/feeling_face.dart';
import '../../../shared/widgets/miro_card.dart';

/// Lima wajah pinguin (HANDOFF 8): `role=radio`. Terpilih = lingkaran
/// amber, border coral, skala 1.08; lainnya abu dan pudar (desain 08).
class FeelingScale extends StatelessWidget {
  const FeelingScale({
    super.key,
    required this.value,
    required this.onChanged,
    this.size = 48,
    this.label,
    this.expand = true,
    this.pad = 8,
  });

  final int? value;
  final ValueChanged<int> onChanged;
  final double size;

  /// Nama grup untuk pembaca layar ("Perasaan Rafi").
  final String? label;

  /// `false` = selebar isinya saja (baris per anak).
  final bool expand;

  /// Ruang di sekitar wajah (desain: orang tua 8, anak 10).
  final double pad;

  @override
  Widget build(BuildContext context) {
    final box = size + pad;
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

/// Abu-abu untuk wajah yang tidak dipilih (`filter: grayscale(1)`).
const _grayscale = ColorFilter.matrix(<double>[
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0, 0, 0, 1, 0, //
]);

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
                    color: selected ? MiroColors.cream100 : null,
                    shape: BoxShape.circle,
                    border: selected
                        ? Border.all(color: MiroColors.coral500, width: 2)
                        : null,
                  ),
                  child: dim
                      ? ColorFiltered(
                          colorFilter: _grayscale,
                          child: FeelingFace(level: level, size: size),
                        )
                      : FeelingFace(level: level, size: size),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu putih bergaris tanpa lip (desain 08), isi berjarak 10.
class FeelCard extends StatelessWidget {
  const FeelCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return MiroCard(
      lip: 0,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, w) in children.indexed) ...[
            if (i > 0) const SizedBox(height: 10),
            w,
          ],
        ],
      ),
    );
  }
}

class FeelLabel extends StatelessWidget {
  const FeelLabel({super.key, required this.text, this.value});

  final String text;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(text, style: MiroText.title)),
        if (value != null)
          Text(
            value!,
            style: MiroText.label.copyWith(
              color: MiroColors.coral700,
              fontWeight: FontWeight.w900,
            ),
          ),
      ],
    );
  }
}
