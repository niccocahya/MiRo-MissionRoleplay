import 'package:flutter/material.dart';

import '../../core/theme/miro_tokens.dart';
import 'miro_pressable.dart';

/// Chip yang bisa dipilih (DESIGN_SYSTEM §7.4): usia, filter memori, rentang
/// usia kelas. Tinggi 36 (atau 32), radius penuh, lip 2. Terpilih: navy
/// dengan teks putih. Selalu dipakai di dalam `Wrap` agar tidak terpotong.
class MiroChip extends StatelessWidget {
  const MiroChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.leading,
    this.small = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  /// Avatar/ikon kecil di kiri (mis. avatar anak di filter Memori 09).
  final Widget? leading;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final height = small ? 32.0 : 36.0;
    return MiroPressable(
      onTap: onTap,
      selected: selected,
      semanticsLabel: label,
      excludeChildSemantics: true,
      color: selected ? MiroColors.navy900 : MiroColors.surface,
      lipColor: selected ? MiroColors.navy950 : MiroColors.line,
      lip: MiroLip.iconButton,
      radius: MiroRadius.pill,
      border: selected ? null : Border.all(color: MiroColors.line, width: 2),
      padding: EdgeInsets.fromLTRB(
        leading != null ? MiroSpace.x1 : 14,
        0,
        14,
        0,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: height - 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leading != null) ...[
              leading!,
              const SizedBox(width: MiroSpace.x2),
            ],
            Flexible(
              child: Text(
                label,
                style: MiroText.bodyStrong.copyWith(
                  fontWeight: FontWeight.w900,
                  color: selected ? MiroColors.white : MiroColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ukuran label: `s` meta kecil (12 px, "15 menit"), `m` chip hadiah
/// tinggi 32 (13 px, 34), `l` chip hadiah besar (15 px, ikon 20; 03, 05).
enum MiroPillSize { s, m, l }

/// Warna label kecil non-interaktif.
enum MiroPillTone { amber, gold, sky, green, coral, navy, white, teacher }

/// Label kecil non-interaktif tanpa lip ("Misi pertama", "Rekor 21",
/// tingkat lencana, chip durasi). Bukan tombol (DESIGN_SYSTEM §0 D1).
class MiroPill extends StatelessWidget {
  const MiroPill({
    super.key,
    required this.label,
    this.tone = MiroPillTone.white,
    this.icon,
    this.role,
    this.size = MiroPillSize.s,
    this.outlined = false,
  });

  final String label;
  final MiroPillTone tone;
  final MiroPillSize size;

  /// Garis 2 px warna teks pudar (lencana di Perayaan 05).
  final bool outlined;
  final IconData? icon;

  /// Jika diisi, teks memakai warna lip peran di latar putih ("Koki").
  final MiroRole? role;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = role != null
        ? (MiroColors.white, role!.lip)
        : switch (tone) {
            MiroPillTone.amber => (MiroColors.amber100, MiroColors.amber800),
            MiroPillTone.gold => (MiroColors.amber500, MiroColors.navy900),
            MiroPillTone.sky => (MiroColors.sky50, MiroColors.sky700),
            MiroPillTone.green => (MiroColors.green100, MiroColors.green700),
            MiroPillTone.coral => (MiroColors.coral100, MiroColors.coral700),
            MiroPillTone.navy => (MiroColors.navy800, MiroColors.sky300),
            MiroPillTone.white => (MiroColors.white, MiroColors.ink),
            MiroPillTone.teacher => (
                MiroColors.teacherLine,
                MiroColors.navy900,
              ),
          };
    final (padding, iconSize, style) = switch (size) {
      MiroPillSize.s => (
          const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          14.0,
          MiroText.small,
        ),
      MiroPillSize.m => (
          const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          16.0,
          MiroText.label.copyWith(fontWeight: FontWeight.w900),
        ),
      MiroPillSize.l => (
          EdgeInsets.fromLTRB(icon != null ? 8 : 12, 6, 12, 6),
          20.0,
          MiroText.cardTitle,
        ),
    };
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(MiroRadius.pill),
        border: outlined
            ? Border.all(color: fg.withValues(alpha: .45), width: 2)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: iconSize, color: fg),
            SizedBox(width: size == MiroPillSize.s ? MiroSpace.x1 : 6),
          ],
          Flexible(
            child: Text(
              label,
              style: style.copyWith(color: fg),
            ),
          ),
        ],
      ),
    );
  }
}
