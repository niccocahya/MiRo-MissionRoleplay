import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/game/streak.dart';
import '../../core/l10n/tr.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../shared/icons/game_icons.dart';
import '../../shared/widgets/adventure/streak_card.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/layout/miro_nav.dart';
import '../../shared/widgets/mascot/mascot.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_text_link.dart';

/// Streak terhenti (HANDOFF 45): sekali per kejadian, nada tidak
/// menyalahkan. Pemulihan dengan ikan menunggu kolom `fish` dan
/// `streak_events` (migrasi 0001/0008), jadi belum ditampilkan.
class StreakRestartPage extends StatelessWidget {
  const StreakRestartPage({
    super.key,
    required this.brokenCount,
    required this.week,
  });

  final int brokenCount;
  final List<DayStatus> week;

  @override
  Widget build(BuildContext context) {
    void close() =>
        context.canPop() ? context.pop() : context.go(Routes.adventure);
    return CelebrationLayout(
      navy: true,
      visual: const Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          MascotImage(pose: MascotPose.sad, height: 170, width: 130),
          SizedBox(width: MiroSpace.x2),
          Padding(
            padding: EdgeInsets.only(bottom: MiroSpace.x4),
            child: StreakCrystal(size: 64, state: CrystalState.broken),
          ),
        ],
      ),
      title: context.tr('broken.headline'),
      subtitle: context.tr('broken.title', args: {'n': brokenCount}),
      content: Column(
        children: [
          Text(
            context.tr('broken.body'),
            textAlign: TextAlign.center,
            style: MiroText.bodyLg.copyWith(color: MiroColors.sky200),
          ),
          const SizedBox(height: MiroSpace.x5),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
            decoration: BoxDecoration(
              color: MiroColors.navy800,
              borderRadius: BorderRadius.circular(MiroRadius.xl),
            ),
            child: CrystalWeek(week: week),
          ),
        ],
      ),
      footer: MiroStickyFooter(
        primary: MiroButton(
          label: context.tr('broken.start'),
          onPressed: close,
        ),
        secondary: MiroTextLink(
          label: context.tr('common.later'),
          tone: MiroTextLinkTone.sky,
          onPressed: close,
        ),
      ),
    );
  }
}
