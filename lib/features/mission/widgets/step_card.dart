import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/l10n/tr.dart';
import '../../../core/theme/miro_tokens.dart';
import '../../../shared/icons/game_icons.dart';
import '../../../shared/widgets/dashed.dart';
import '../../../shared/widgets/mascot/mascot.dart';
import '../../../shared/widgets/miro_chip.dart';
import '../../../shared/widgets/miro_icon_button.dart';

/// Kartu satu langkah misi (DESIGN_SYSTEM §7.13, HANDOFF 4): panel
/// ilustrasi + label langkah + tombol suara (B8), judul, instruksi, Tips
/// yang bisa dilipat, dan baris "Berikutnya".
class StepCard extends StatelessWidget {
  const StepCard({
    super.key,
    required this.role,
    required this.stepLabel,
    required this.title,
    required this.body,
    required this.nextLabel,
    required this.tipsTitle,
    required this.onSpeak,
    required this.tipsOpen,
    required this.onToggleTips,
    this.tips,
    this.imageUrl,
    this.titleFocus,
  });

  final MiroRole role;
  final String stepLabel;
  final String title;
  final String body;
  final String nextLabel;
  final String tipsTitle;
  final String? tips;
  final String? imageUrl;
  final VoidCallback onSpeak;
  final bool tipsOpen;
  final VoidCallback onToggleTips;

  /// Fokus pindah ke judul saat langkah berganti (HANDOFF 4 aksesibilitas).
  final FocusNode? titleFocus;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    return Container(
      decoration: BoxDecoration(
        color: MiroColors.surface,
        borderRadius: BorderRadius.circular(MiroRadius.xxl),
        border: Border.all(color: MiroColors.line, width: 2),
      ),
      padding: const EdgeInsets.all(MiroSpace.x5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 150,
            decoration: BoxDecoration(
              color: MiroColors.sky50,
              borderRadius: BorderRadius.circular(MiroRadius.xl),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (url != null && url.isNotEmpty)
                  CachedNetworkImage(
                    imageUrl: url,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) =>
                        MascotImage(pose: MascotPose.winFor(role), height: 140),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: MascotImage(
                      pose: role == MiroRole.chef
                          ? MascotPose.cooking
                          : MascotPose.winFor(role),
                      height: 144,
                    ),
                  ),
                Positioned(
                  left: 12,
                  top: 12,
                  child: MiroPill(label: stepLabel, role: role),
                ),
                Positioned(
                  right: 8,
                  top: 8,
                  child: MiroIconButton(
                    icon: PhosphorIcons.speakerHigh(PhosphorIconsStyle.bold),
                    label: context.tr('play.listen'),
                    onPressed: onSpeak,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Focus(
            focusNode: titleFocus,
            child: Semantics(
              header: true,
              liveRegion: true,
              child: Text(title, style: MiroText.h2),
            ),
          ),
          const SizedBox(height: MiroSpace.x2),
          Text(body, style: MiroText.bodyLg),
          if (tips != null && tips!.isNotEmpty) ...[
            const SizedBox(height: 14),
            _Tips(
              title: tipsTitle,
              text: tips!,
              open: tipsOpen,
              onToggle: onToggleTips,
            ),
          ],
          const SizedBox(height: MiroSpace.x4),
          const SizedBox(
            height: 2,
            child: RotatedBox(
              quarterTurns: 1,
              child: DashedLine(color: MiroColors.navy100, width: 2),
            ),
          ),
          const SizedBox(height: MiroSpace.x3),
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: MiroColors.navy50,
                  borderRadius: BorderRadius.circular(MiroRadius.sm),
                ),
                child: Icon(
                  PhosphorIcons.arrowRight(PhosphorIconsStyle.bold),
                  size: 16,
                  color: MiroColors.navy600,
                ),
              ),
              const SizedBox(width: MiroSpace.x3),
              Expanded(
                child: Text(
                  nextLabel,
                  style: MiroText.label.copyWith(color: MiroColors.ink2),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tips extends StatelessWidget {
  const _Tips({
    required this.title,
    required this.text,
    required this.open,
    required this.onToggle,
  });

  final String title;
  final String text;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: MiroColors.sky50,
        borderRadius: BorderRadius.circular(MiroRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: open,
            child: InkWell(
              borderRadius: BorderRadius.circular(MiroRadius.lg),
              onTap: onToggle,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: Row(
                    children: [
                      const TipIcon(size: 32),
                      const SizedBox(width: 10),
                      Expanded(child: Text(title, style: MiroText.title)),
                      AnimatedRotation(
                        turns: open ? 0.5 : 0,
                        duration: MiroMotion.base,
                        child: Icon(
                          PhosphorIcons.caretDown(PhosphorIconsStyle.bold),
                          size: 18,
                          color: MiroColors.navy700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(54, 0, 14, 14),
              child: Text(
                text,
                style: MiroText.body.copyWith(color: MiroColors.ink2),
              ),
            ),
        ],
      ),
    );
  }
}
