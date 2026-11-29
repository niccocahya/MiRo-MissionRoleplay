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
                style: MiroText.bodyLg.copyWith(color: MiroColors.ink2),
              ),
            ],
            if (peak && data.requirements.isNotEmpty) ...[
              const SizedBox(height: MiroSpace.x4),
              _Requirements(items: data.requirements),
              const SizedBox(height: MiroSpace.x3),
              _Rewards(title: data.rewardTitle ?? '', xp: m.xpReward),
            ],
            if (!peak && tools.isNotEmpty) ...[
              const SizedBox(height: MiroSpace.x5),
              _Needs(tools: tools),
            ],
            if (!peak && steps.isNotEmpty) ...[
              const SizedBox(height: MiroSpace.x5),
              Text(
                context.tr('detail.steps', args: {'n': steps.length}),
                style: MiroText.title,
              ),
              const SizedBox(height: MiroSpace.x2),
              for (var i = 0; i < steps.length; i++)
                _StepLine(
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

class _Needs extends StatelessWidget {
  const _Needs({required this.tools});

  final List<String> tools;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: MiroColors.navy50,
        borderRadius: BorderRadius.circular(MiroRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.tr('detail.needs'), style: MiroText.title),
          const SizedBox(height: MiroSpace.x2),
          LayoutBuilder(
            builder: (context, c) => Wrap(
              runSpacing: 6,
              children: [
                for (final t in tools)
                  SizedBox(
                    width: c.maxWidth / 2,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 8, right: 8),
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: MiroColors.sky500,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            t,
                            style: MiroText.bodyStrong
                                .copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepLine extends StatelessWidget {
  const _StepLine({required this.n, required this.text, required this.role});

  final int n;
  final String text;
  final MiroRole role;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: MiroSpace.x2),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: role.soft,
              borderRadius: BorderRadius.circular(MiroRadius.sm),
            ),
            child: Text(
              '$n',
              style: MiroText.label.copyWith(
                color: role.lip,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: MiroSpace.x3),
          Expanded(
            child: Text(
              text,
              style: MiroText.bodyStrong.copyWith(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }
}

class _Requirements extends StatelessWidget {
  const _Requirements({required this.items});

  final List<(String, bool)> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(MiroSpace.x4),
      decoration: BoxDecoration(
        color: MiroColors.cream100,
        borderRadius: BorderRadius.circular(MiroRadius.lg),
        border: Border.all(color: MiroColors.amber200, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('capstone.requirements'),
            style: MiroText.title.copyWith(color: MiroColors.amber800),
          ),
          const SizedBox(height: MiroSpace.x2),
          for (final (text, met) in items)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: met ? MiroColors.green600 : MiroColors.white,
                      shape: BoxShape.circle,
                      border: met
                          ? null
                          : Border.all(color: MiroColors.navy200, width: 2),
                    ),
                    child: met
                        ? Icon(
                            PhosphorIcons.check(PhosphorIconsStyle.bold),
                            size: 14,
                            color: MiroColors.white,
                          )
                        : null,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      text,
                      style: MiroText.bodyStrong.copyWith(
                        fontWeight: FontWeight.w800,
                        color: met ? MiroColors.ink : MiroColors.navy500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Rewards extends StatelessWidget {
  const _Rewards({required this.title, required this.xp});

  final String title;
  final int xp;

  @override
  Widget build(BuildContext context) {
    Widget tile(String label, String value, {required bool dark}) => Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          decoration: BoxDecoration(
            color: dark ? MiroColors.navy900 : MiroColors.amber75,
            borderRadius: BorderRadius.circular(MiroRadius.lg),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: MiroText.label.copyWith(
                  color: dark ? MiroColors.amber500 : MiroColors.amber800,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                value,
                style: dark
                    ? MiroText.bodyStrong.copyWith(
                        color: MiroColors.white,
                        fontWeight: FontWeight.w900,
                      )
                    : MiroText.h2,
              ),
            ],
          ),
        );
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: tile(context.tr('capstone.reward'), title, dark: true),
          ),
          const SizedBox(width: 10),
          Expanded(child: tile('XP', '+$xp', dark: false)),
        ],
      ),
    );
  }
}
