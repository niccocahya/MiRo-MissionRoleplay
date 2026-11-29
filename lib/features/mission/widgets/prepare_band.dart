import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/l10n/tr.dart';
import '../../../core/theme/miro_tokens.dart';
import '../../../shared/widgets/miro_pressable.dart';

/// Baris "Siapkan dulu" di atas kartu langkah (HANDOFF 4): chip bahan yang
/// bisa dicentang dan membungkus ke baris berikutnya.
class PrepareBand extends StatelessWidget {
  const PrepareBand({
    super.key,
    required this.role,
    required this.tools,
    required this.ready,
    required this.onToggle,
  });

  final MiroRole role;
  final List<String> tools;
  final Set<int> ready;
  final ValueChanged<int> onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: role.soft,
        borderRadius: BorderRadius.circular(MiroRadius.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('play.prepare'),
                  style: MiroText.title.copyWith(fontSize: 15),
                ),
              ),
              Semantics(
                liveRegion: true,
                child: Text(
                  context.tr(
                    'play.ready',
                    args: {'n': ready.length, 'total': tools.length},
                  ),
                  style: MiroText.label.copyWith(
                    color: MiroColors.ink2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < tools.length; i++)
                _ToolChip(
                  label: tools[i],
                  checked: ready.contains(i),
                  role: role,
                  onTap: () => onToggle(i),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ToolChip extends StatelessWidget {
  const _ToolChip({
    required this.label,
    required this.checked,
    required this.role,
    required this.onTap,
  });

  final String label;
  final bool checked;
  final MiroRole role;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: checked,
      child: MiroPressable(
        onTap: onTap,
        color: MiroColors.surface,
        lipColor: checked ? role.lip : MiroColors.line,
        lip: MiroLip.iconButton,
        radius: MiroRadius.pill,
        border: Border.all(
          color: checked ? role.base : MiroColors.line,
          width: 2,
        ),
        selected: checked,
        padding: const EdgeInsets.fromLTRB(10, 7, 14, 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: checked ? role.base : MiroColors.surface,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: checked ? role.base : MiroColors.navy300,
                  width: 2,
                ),
              ),
              child: checked
                  ? Icon(
                      PhosphorIcons.check(PhosphorIconsStyle.bold),
                      size: 12,
                      color: MiroColors.white,
                    )
                  : null,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: MiroText.label.copyWith(
                  color: MiroColors.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
