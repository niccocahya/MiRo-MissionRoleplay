import 'package:flutter/material.dart';

import '../../../core/l10n/tr.dart';
import '../../../core/theme/miro_tokens.dart';
import '../../../data/repositories/phase5_repositories.dart';
import '../../../shared/icons/game_icons.dart';
import '../../../shared/widgets/dashed.dart';
import '../../../shared/widgets/miro_button.dart';
import '../../../shared/widgets/miro_card.dart';
import '../../../shared/widgets/motion/miro_motion.dart';

/// Saldo ikan, kartu peti harian, dan toko Pembeku Streak (HANDOFF 10).
class FishPill extends StatelessWidget {
  const FishPill({super.key, required this.fish});

  final int fish;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: MiroColors.white,
        borderRadius: BorderRadius.circular(MiroRadius.pill),
        border: Border.all(color: MiroColors.line, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const FishIcon(size: 22),
          const SizedBox(width: 6),
          Text(
            '$fish',
            style: MiroText.title.copyWith(color: MiroColors.amber800),
          ),
        ],
      ),
    );
  }
}

class ChestCard extends StatelessWidget {
  const ChestCard({
    super.key,
    required this.chest,
    required this.unlocked,
    required this.left,
    required this.busy,
    required this.onOpen,
  });

  final ChestState chest;
  final bool unlocked;
  final int left;
  final bool busy;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final opened = chest.opened;
    final title = opened
        ? context.tr('chest.openedTitle')
        : unlocked
            ? context.tr('chest.readyTitle')
            : context.tr('chest.lockedTitle');
    final body = !chest.serverReady
        ? context.tr('chest.serverWait')
        : unlocked
            ? context.tr('chest.readyBody')
            : context.tr('chest.lockedBody', args: {'n': left});
    return MiroCard(
      variant: MiroCardVariant.reward,
      radius: MiroRadius.xxl,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              opened
                  ? const MiroPopIn(child: ChestIcon(width: 84, open: true))
                  : const MiroFloat(child: ChestIcon(width: 84)),
              const SizedBox(width: MiroSpace.x4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: MiroText.h3),
                    if (!opened) ...[
                      const SizedBox(height: 4),
                      Text(
                        body,
                        style:
                            MiroText.label.copyWith(color: MiroColors.amber800),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: MiroSpace.x4),
          if (opened)
            DashedBorder(
              color: MiroColors.amber500,
              radius: MiroRadius.lg,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    chest.freeze
                        ? context.tr('chest.openedFreeze')
                        : context
                            .tr('chest.openedFish', args: {'n': chest.fish}),
                    textAlign: TextAlign.center,
                    style: MiroText.title.copyWith(color: MiroColors.amber800),
                  ),
                ),
              ),
            )
          else
            MiroButton(
              label: context.tr('chest.open'),
              variant: MiroButtonVariant.reward,
              loading: busy,
              onPressed: unlocked && chest.serverReady ? onOpen : null,
            ),
        ],
      ),
    );
  }
}

class FreezeShop extends StatelessWidget {
  const FreezeShop({
    super.key,
    required this.owned,
    required this.enabled,
    required this.onBuy,
  });

  final int owned;
  final bool enabled;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    return MiroCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: MiroColors.sky50,
              borderRadius: BorderRadius.circular(MiroRadius.md),
            ),
            child: const Stack(
              children: [
                Center(child: StreakCrystal(size: 30)),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: SnowflakeIcon(size: 18),
                ),
              ],
            ),
          ),
          const SizedBox(width: MiroSpace.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('freeze.title'), style: MiroText.cardTitle),
                Text(
                  context.tr('freeze.body', args: {'n': owned}),
                  style: MiroText.label.copyWith(color: MiroColors.ink2),
                ),
              ],
            ),
          ),
          const SizedBox(width: MiroSpace.x2),
          MiroButton(
            label: '100',
            semanticsLabel: context.tr('freeze.buy'),
            variant: MiroButtonVariant.secondary,
            size: MiroButtonSize.s,
            expand: false,
            icon: null,
            onPressed: enabled ? onBuy : null,
          ),
        ],
      ),
    );
  }
}
