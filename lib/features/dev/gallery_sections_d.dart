import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/game/badges.dart';
import '../../core/game/mission_path.dart';
import '../../core/game/streak.dart';
import '../../core/theme/miro_tokens.dart';
import '../../shared/icons/badge_hex.dart';
import '../../shared/widgets/adventure/mission_timeline.dart';
import '../../shared/widgets/adventure/role_tabs.dart';
import '../../shared/widgets/adventure/streak_card.dart';
import '../../shared/widgets/celebrate/stat_tile.dart';
import '../../shared/widgets/dashed.dart';
import 'gallery_scaffold.dart';

/// Galeri bagian 7: widget loop misi (Fase 4).
class GalleryAdventure extends StatefulWidget {
  const GalleryAdventure({super.key});

  @override
  State<GalleryAdventure> createState() => _GalleryAdventureState();
}

class _GalleryAdventureState extends State<GalleryAdventure> {
  String _role = 'chef';

  static const _week = [
    DayStatus.done,
    DayStatus.done,
    DayStatus.freeze,
    DayStatus.done,
    DayStatus.today,
    DayStatus.future,
    DayStatus.future,
  ];

  @override
  Widget build(BuildContext context) {
    const role = MiroRole.chef;
    return GallerySection(
      title: 'Loop misi',
      children: [
        StreakCard(
          streak: const StreakState(
            count: 12,
            todayMinutes: 10,
            goal: 15,
            week: _week,
            brokenOn: null,
          ),
          record: 21,
          who: 'Bunda',
          onTap: () {},
        ),
        const NewUserStreakCard(childName: 'Rafi', week: _week),
        RoleTabs(
          padding: EdgeInsets.zero,
          activeId: _role,
          onChange: (id) => setState(() => _role = id),
          items: [
            for (final r in MiroRole.values)
              RoleTabItem(id: r.name, label: r.name, role: r),
          ],
        ),
        MissionTimeline(
          role: role,
          rows: [
            TimelineRow(
              badge: const TimelineBadge(
                state: MissionRowState.perfect,
                number: 1,
                role: role,
              ),
              card: MissionListCard(
                title: 'Salad Pelangi',
                status: 'Sempurna',
                statusColor: MiroColors.amber800,
                detail: 'Kognitif',
                semanticsLabel: 'Misi 1',
                onTap: () {},
              ),
            ),
            TimelineRow(
              badgeTop: 22,
              badge: const TimelineBadge(
                state: MissionRowState.active,
                number: 2,
                role: role,
              ),
              card: MissionActiveCard(
                role: role,
                tag: 'Misi berikutnya',
                title: 'Membuat Bola Biskuit',
                chips: const ['15 mnt', 'Motorik'],
                startLabel: 'MULAI MISI',
                onStart: () {},
                onOpen: () {},
              ),
            ),
            TimelineRow(
              badge: const TimelineBadge(
                state: MissionRowState.locked,
                number: 3,
                role: role,
                capstone: true,
              ),
              card: MissionListCard(
                title: 'Piknik Koki',
                status: 'Misi Puncak',
                statusColor: MiroColors.amber800,
                detail: '30 menit',
                semanticsLabel: 'Misi 3',
                locked: true,
                capstone: true,
                onTap: () {},
              ),
            ),
          ],
        ),
        const Row(
          children: [
            Expanded(
              child: StatTile(
                label: 'XP',
                color: MiroColors.amber500,
                lipColor: MiroColors.amber600,
                child: Text('+25', style: MiroText.h3),
              ),
            ),
            SizedBox(width: 10),
            BadgeHex(
                tier: BadgeTier.bronze, icon: PhosphorIconsBold.cookingPot,),
            BadgeHex(
                tier: BadgeTier.silver, icon: PhosphorIconsBold.palette,),
            BadgeHex(tier: BadgeTier.none, icon: PhosphorIconsBold.medal),
          ],
        ),
        const DashedBorder(
          color: MiroColors.sky400,
          radius: MiroRadius.lg,
          child:
              SizedBox(height: 56, child: Center(child: Text('DashedBorder'))),
        ),
      ],
    );
  }
}
