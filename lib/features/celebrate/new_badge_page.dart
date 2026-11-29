import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/game/badges.dart';
import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/models/models.dart';
import '../../shared/icons/badge_hex.dart';
import '../../shared/widgets/dashed.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/layout/miro_nav.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_chip.dart';
import '../../shared/widgets/miro_progress.dart';
import '../../shared/widgets/miro_text_link.dart';
import '../../shared/widgets/motion/miro_motion.dart';
import '../adventure/labels.dart';
import '../mission/mission_run_controller.dart';

/// Ikon per lencana bertingkat.
IconData badgeIcon(String id) => switch (id) {
      'doctor_diligent' => PhosphorIcons.firstAid(PhosphorIconsStyle.bold),
      'chef_diligent' => PhosphorIcons.cookingPot(PhosphorIconsStyle.bold),
      'artist_diligent' => PhosphorIcons.palette(PhosphorIconsStyle.bold),
      'teacher_diligent' =>
        PhosphorIcons.chalkboardTeacher(PhosphorIconsStyle.bold),
      'athlete_diligent' => PhosphorIcons.medal(PhosphorIconsStyle.bold),
      'moment_keeper' => PhosphorIcons.camera(PhosphorIconsStyle.bold),
      _ => PhosphorIcons.calendarCheck(PhosphorIconsStyle.bold),
    };

/// Lencana baru (HANDOFF 31): layar penuh navy, satu lencana per layar,
/// berurutan jika lebih dari satu. Setelah yang terakhir: Beranda.
class NewBadgePage extends ConsumerStatefulWidget {
  const NewBadgePage({super.key});

  @override
  ConsumerState<NewBadgePage> createState() => _NewBadgePageState();
}

class _NewBadgePageState extends ConsumerState<NewBadgePage> {
  int _i = 0;

  Future<void> _finish(String route, {Object? extra}) async {
    context.go(Routes.adventure);
    if (route != Routes.adventure) context.push(route, extra: extra);
    await ref.read(missionRunProvider.notifier).discard();
  }

  @override
  Widget build(BuildContext context) {
    final run = ref.watch(missionRunProvider);
    final saved = run?.saved;
    if (run == null || saved == null) return const SizedBox.shrink();
    final kids = ref.watch(childrenProvider).value ?? const <ChildProfile>[];
    final items = [
      for (final e in saved.badges.entries)
        for (final b in e.value) (e.key, b),
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    final (childId, award) = items[_i.clamp(0, items.length - 1)];
    final child = kids.where((k) => k.id == childId).firstOrNull;
    final def = kTieredBadges.firstWhere((d) => d.id == award.badgeId);
    final count = switch (award.tier) {
      BadgeTier.gold => def.gold,
      BadgeTier.silver => def.silver,
      _ => def.bronze,
    };
    final next = def.nextTarget(count);
    final nextTier = award.tier == BadgeTier.bronze ? 'silver' : 'gold';
    final roleId = award.badgeId.replaceAll('_diligent', '');
    final body = next == null
        ? context.tr('badge.maxBody')
        : award.badgeId == 'consistent'
            ? context.tr(
                'badge.streakBody',
                args: {
                  'n': count,
                  'target': next,
                  'next': context.tr('badge.tier.$nextTier'),
                },
              )
            : context.tr(
                'badge.roleBody',
                args: {
                  'n': count,
                  'role': context.roleShort(
                    RoleData(id: roleId, nameId: roleId, nameEn: roleId),
                  ),
                  'left': next - count,
                  'next': context.tr('badge.tier.$nextTier'),
                },
              );
    final last = _i >= items.length - 1;

    return CelebrationLayout(
      navy: true,
      visual: Column(
        children: [
          // Desain 31: lencana di tengah cincin halo amber (240 px).
          SizedBox.square(
            dimension: 240,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: DashedBorder(
                    color: MiroColors.amber500.withValues(alpha: .45),
                    radius: 120,
                    child: const SizedBox.expand(),
                  ),
                ),
                _halo(200, .08),
                _halo(160, .18),
                MiroPopIn(
                  key: ValueKey(_i),
                  child: BadgeHex(
                    tier: award.tier,
                    icon: badgeIcon(award.badgeId),
                    size: 130,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: MiroSpace.x2),
          Text(
            context.tr('badge.newFor', args: {'name': child?.name ?? ''}),
            style: MiroText.title.copyWith(color: MiroColors.amber500),
          ),
        ],
      ),
      title: context.tr('badge.${award.badgeId}.title'),
      content: Column(
        children: [
          MiroPill(
            label: context.tr(
              'badge.tierLabel',
              args: {'tier': context.tr('badge.tier.${award.tier.name}')},
            ),
            tone: MiroPillTone.gold,
          ),
          const SizedBox(height: MiroSpace.x3),
          Text(
            body,
            textAlign: TextAlign.center,
            style: MiroText.bodyLg.copyWith(color: MiroColors.sky200),
          ),
          if (next != null) ...[
            const SizedBox(height: MiroSpace.x4),
            MiroProgressBar(value: count / next, track: MiroColors.navy700),
            const SizedBox(height: 6),
            Text(
              context.tr('badge.progress', args: {'n': count, 'total': next}),
              style: MiroText.label.copyWith(color: MiroColors.sky300),
            ),
          ],
        ],
      ),
      footer: MiroStickyFooter(
        primary: MiroButton(
          label: context.tr('done.continue'),
          variant: MiroButtonVariant.reward,
          onPressed: last
              ? () => _finish(Routes.adventure)
              : () => setState(() => _i++),
        ),
        secondary: MiroTextLink(
          label: context.tr('badge.collection'),
          tone: MiroTextLinkTone.sky,
          onPressed: () => _finish(Routes.badges, extra: child),
        ),
      ),
    );
  }

  Widget _halo(double size, double alpha) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: MiroColors.amber500.withValues(alpha: alpha),
        ),
      );
}
