import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/l10n/tr.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/models/models.dart';
import '../widgets/layout/miro_layout.dart';
import '../widgets/mascot/mascot.dart';
import '../widgets/miro_button.dart';
import '../widgets/miro_chip.dart';
import '../widgets/miro_icon_button.dart';
import '../widgets/miro_sheet.dart';
import 'mission_detail_parts.dart';

/// Isi sheet Detail misi (18) dan Misi Puncak (47) yang sudah diterjemahkan.
class MissionDetailData {
  const MissionDetailData({
    required this.mission,
    required this.role,
    required this.pill,
    required this.chips,
    required this.startLabel,
    this.canStart = true,
    this.requirements = const [],
    this.rewardTitle,
    this.skillChipFrom = 99,
  });

  final MissionData mission;
  final MiroRole role;

  /// "Koki Kecil, misi 3" atau "Misi Puncak".
  final String pill;
  final List<String> chips;
  final String startLabel;
  final bool canStart;

  /// Syarat Misi Puncak: (teks, terpenuhi).
  final List<(String, bool)> requirements;

  /// "Sertifikat Koki Kecil" (47).
  final String? rewardTitle;

  /// Indeks chip pertama yang berupa poin keahlian (berlatar biru).
  final int skillChipFrom;
}

/// Sheet detail misi (HANDOFF 18, 47). Ikon hati = favorit (B10).
class MissionDetailSheet extends StatelessWidget {
  const MissionDetailSheet({
    super.key,
    required this.data,
    required this.lang,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onStart,
  });

  final MissionDetailData data;
  final String lang;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final m = data.mission;
    final peak = m.isCapstone;
    final tools = m.tools(lang);
    final steps = m.steps(lang);
    return MiroSheet(
      topGap: 70,
      hero: _Hero(
        data: data,
        isFavorite: isFavorite,
        onToggleFavorite: onToggleFavorite,
      ),
      footer: MiroButton(
        label: data.startLabel,
        icon:
            data.canStart ? null : PhosphorIcons.lock(PhosphorIconsStyle.bold),
        onPressed: data.canStart
            ? () {
                Navigator.of(context).pop();
                onStart();
              }
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: MiroSpace.x5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(m.title(lang), style: MiroText.h2),
            ),
            const SizedBox(height: MiroSpace.x3),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < data.chips.length; i++)
                  MiroPill(
                    label: data.chips[i],
                    size: MiroPillSize.m,
                    tone: i >= data.skillChipFrom && !peak
                        ? MiroPillTone.sky
                        : MiroPillTone.white,
                  ),
              ],
            ),
            if (m.description(lang).isNotEmpty) ...[
              const SizedBox(height: MiroSpace.x4),
              Text(
                m.description(lang),
                style: MiroText.body.copyWith(color: MiroColors.ink2),
              ),
            ],
            if (peak && data.requirements.isNotEmpty) ...[
              const SizedBox(height: MiroSpace.x4),
              DetailRequirements(items: data.requirements),
              const SizedBox(height: MiroSpace.x3),
              DetailRewards(title: data.rewardTitle ?? '', xp: m.xpReward),
            ],
            if (!peak && tools.isNotEmpty) ...[
              const SizedBox(height: MiroSpace.x5),
              DetailNeeds(tools: tools),
            ],
            if (!peak && steps.isNotEmpty) ...[
              const SizedBox(height: MiroSpace.x5),
              Text(
                context.tr('detail.steps', args: {'n': steps.length}),
                style: MiroText.cardTitle,
              ),
              const SizedBox(height: MiroSpace.x2),
              for (var i = 0; i < steps.length; i++)
                DetailStepLine(
                  n: i + 1,
                  text: steps[i].title ??
                      context.tr('detail.stepN', args: {'n': i + 1}),
                  role: data.role,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.data,
    required this.isFavorite,
    required this.onToggleFavorite,
  });

  final MissionDetailData data;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final peak = data.mission.isCapstone;
    final pose = data.role == MiroRole.chef && !peak
        ? MascotPose.cooking
        : MascotPose.winFor(data.role);
    return SizedBox(
      height: 180,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (peak)
            const MoodBackground(navy: true)
          else
            ColoredBox(color: data.role.soft),
          Padding(
            padding: const EdgeInsets.only(top: 28),
            child: MascotImage(pose: pose, height: 152),
          ),
          Positioned(
            left: MiroSpace.x4,
            top: 22,
            child: MiroPill(
              label: data.pill,
              tone: peak ? MiroPillTone.gold : MiroPillTone.white,
              icon: peak ? PhosphorIcons.crown(PhosphorIconsStyle.bold) : null,
            ),
          ),
          Positioned(
            right: MiroSpace.x4,
            top: 14,
            child: Row(
              children: [
                if (!peak)
                  MiroIconButton(
                    icon: isFavorite
                        ? PhosphorIcons.heart(PhosphorIconsStyle.fill)
                        : PhosphorIcons.heart(PhosphorIconsStyle.bold),
                    iconColor:
                        isFavorite ? MiroColors.coral600 : MiroColors.ink,
                    label: isFavorite
                        ? context.tr('detail.favoriteRemove')
                        : context.tr('detail.favoriteAdd'),
                    onPressed: onToggleFavorite,
                  ),
                const SizedBox(width: MiroSpace.x2),
                MiroIconButton(
                  icon: PhosphorIcons.x(PhosphorIconsStyle.bold),
                  label: context.tr('common.close'),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
