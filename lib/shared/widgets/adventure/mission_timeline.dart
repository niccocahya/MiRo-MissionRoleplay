import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/game/mission_path.dart';
import '../../../core/theme/miro_tokens.dart';
import '../../icons/game_icons.dart';
import '../dashed.dart';
import '../mascot/mascot.dart';
import '../miro_button.dart';
import '../miro_card.dart';
import '../miro_chip.dart';
import '../miro_pressable.dart';

/// Daftar misi berbentuk timeline (DESIGN_SYSTEM §7.12): garis putus-putus
/// warna peran di tengah lencana, tiap baris = lencana 40 + kartu.
class MissionTimeline extends StatelessWidget {
  const MissionTimeline({super.key, required this.role, required this.rows});

  final MiroRole role;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          left: 20 - 1.5,
          top: 24,
          bottom: 0,
          child: DashedLine(color: role.base.withValues(alpha: 0.45)),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              rows[i],
            ],
          ],
        ),
      ],
    );
  }
}

/// Satu baris timeline: lencana nomor di kiri, kartu di kanan.
class TimelineRow extends StatelessWidget {
  const TimelineRow({
    super.key,
    required this.badge,
    required this.card,
    this.badgeTop = 10,
  });

  final Widget badge;
  final Widget card;
  final double badgeTop;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: badgeTop),
          child: ExcludeSemantics(child: badge),
        ),
        const SizedBox(width: 12),
        Expanded(child: card),
      ],
    );
  }
}

/// Lencana nomor 40×40 (DESIGN_SYSTEM §7.12).
class TimelineBadge extends StatelessWidget {
  const TimelineBadge({
    super.key,
    required this.state,
    required this.number,
    required this.role,
    this.capstone = false,
  });

  final MissionRowState state;
  final int number;
  final MiroRole role;
  final bool capstone;

  @override
  Widget build(BuildContext context) {
    final (face, lip, border) = switch (state) {
      MissionRowState.done => (role.base, role.lip, null),
      MissionRowState.perfect => (
          MiroColors.amber500,
          MiroColors.amber600,
          null,
        ),
      MissionRowState.active => (MiroColors.white, role.base, role.base),
      MissionRowState.locked => capstone
          ? (MiroColors.amber50, MiroColors.amber200, null)
          : (MiroColors.navy100, MiroColors.navy200, null),
    };
    final Widget icon = switch (state) {
      MissionRowState.done => Icon(
          PhosphorIcons.check(PhosphorIconsStyle.bold),
          color: MiroColors.white,
          size: 22,
        ),
      MissionRowState.perfect => Icon(
          PhosphorIcons.star(PhosphorIconsStyle.fill),
          color: MiroColors.white,
          size: 20,
        ),
      MissionRowState.active => Text('$number', style: MiroText.title),
      MissionRowState.locked => capstone
          ? const CrownIcon(width: 24)
          : Icon(
              PhosphorIcons.lock(PhosphorIconsStyle.bold),
              color: MiroColors.navy300,
              size: 20,
            ),
    };
    return Container(
      width: 40,
      height: 40 + MiroLip.iconButton,
      decoration: BoxDecoration(
        color: lip,
        borderRadius: BorderRadius.circular(MiroRadius.md),
      ),
      alignment: Alignment.topCenter,
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: face,
          borderRadius: BorderRadius.circular(MiroRadius.md),
          border: border == null ? null : Border.all(color: border, width: 3),
        ),
        child: MediaQuery.withNoTextScaling(child: icon),
      ),
    );
  }
}

/// Kartu misi biasa: selesai, sempurna, terkunci, atau Misi Puncak
/// terkunci (DESIGN_SYSTEM §7.12, HANDOFF 47).
class MissionListCard extends StatelessWidget {
  const MissionListCard({
    super.key,
    required this.title,
    required this.status,
    required this.statusColor,
    required this.detail,
    required this.onTap,
    required this.semanticsLabel,
    this.locked = false,
    this.capstone = false,
    this.trailing,
  });

  final String title;
  final String status;
  final Color statusColor;
  final String detail;
  final VoidCallback onTap;
  final String semanticsLabel;
  final bool locked;
  final bool capstone;

  /// Tumpukan avatar anak yang sudah menyelesaikan (profil "Semua anak").
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: MiroText.bodyStrong.copyWith(
                    fontWeight: FontWeight.w900,
                    color: locked && !capstone
                        ? MiroColors.navy500
                        : MiroColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 10,
                  children: [
                    Text(
                      status,
                      style: MiroText.label.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      detail,
                      style: MiroText.label.copyWith(color: MiroColors.navy500),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            trailing!,
            const SizedBox(width: 6),
          ],
          Icon(
            PhosphorIcons.caretRight(PhosphorIconsStyle.bold),
            size: 18,
            color: MiroColors.navy400,
          ),
        ],
      ),
    );

    if (!locked) {
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: MiroCard(
          padding: EdgeInsets.zero,
          radius: MiroRadius.lg,
          onTap: onTap,
          semanticsLabel: semanticsLabel,
          child: ExcludeSemantics(child: content),
        ),
      );
    }
    return MiroPressable(
      onTap: onTap,
      color: capstone ? MiroColors.cream100 : MiroColors.navy50,
      lipColor: capstone ? MiroColors.cream100 : MiroColors.navy50,
      lip: 0,
      radius: MiroRadius.lg,
      semanticsLabel: semanticsLabel,
      excludeChildSemantics: true,
      child: DashedBorder(
        color: capstone ? MiroColors.amber500 : MiroColors.navy200,
        radius: MiroRadius.lg,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: content,
        ),
      ),
    );
  }
}

/// Kartu misi aktif (berikutnya): latar `-soft` peran, Mink berkostum utuh
/// di kanan bawah, tombol MULAI MISI (DESIGN_SYSTEM §7.12).
class MissionActiveCard extends StatelessWidget {
  const MissionActiveCard({
    super.key,
    required this.role,
    required this.tag,
    required this.title,
    required this.chips,
    required this.startLabel,
    required this.onStart,
    required this.onOpen,
  });

  final MiroRole role;
  final String tag;
  final String title;
  final List<String> chips;
  final String startLabel;
  final VoidCallback onStart;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return MiroCard(
      variant: MiroCardVariant.tinted,
      role: role,
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
      onTap: onOpen,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MiroPill(label: tag, role: role),
                const SizedBox(height: 10),
                Text(
                  title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: MiroText.h2,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final c in chips) MiroPill(label: c),
                  ],
                ),
                const SizedBox(height: 14),
                MiroButton(
                  label: startLabel,
                  size: MiroButtonSize.m,
                  expand: false,
                  onPressed: onStart,
                ),
              ],
            ),
          ),
          MascotImage(
            pose: MascotPose.winFor(role),
            height: 128,
            width: 104,
          ),
        ],
      ),
    );
  }
}
