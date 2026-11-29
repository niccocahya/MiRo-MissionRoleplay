import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/game/quests.dart';
import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/miro_tokens.dart';
import '../../core/utils/miro_date.dart';
import '../../data/repositories/phase5_repositories.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/widgets/miro_feedback.dart';
import 'challenge_providers.dart';
import 'widgets/challenge_cards.dart';
import 'widgets/chest_card.dart';

/// Tantangan (HANDOFF 10): peti harian, 3 tantangan hari ini, tantangan
/// mingguan, toko Pembeku Streak.
class ChallengesPage extends ConsumerStatefulWidget {
  const ChallengesPage({super.key});

  @override
  ConsumerState<ChallengesPage> createState() => _ChallengesPageState();
}

class _ChallengesPageState extends ConsumerState<ChallengesPage> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, String failKey) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on AppException {
      if (mounted) showMiroToast(context, context.tr(failKey));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(accountProvider).value;
    final counters = ref.watch(questCountersProvider);
    final quests = ref.watch(todayQuestsProvider).value ?? const <Quest>[];
    final chest = ref.watch(chestProvider).value ?? const ChestState();
    final c = counters.value ?? const QuestCounters();
    final left = quests.where((q) => !questDone(q, c)).length;
    final unlocked = counters.hasValue && chestUnlocked(quests, c);
    final now = ref.watch(clockProvider)().toUtc().add(MiroDate.jakartaOffset);
    final hoursLeft = 24 - now.hour;

    return Scaffold(
      backgroundColor: MiroColors.app,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(questCountersProvider);
            ref.invalidate(chestProvider);
            ref.invalidate(accountProvider);
            await ref.read(questCountersProvider.future);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, MiroSpace.x8),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        context.tr('challenges.title'),
                        style: MiroText.h1,
                      ),
                    ),
                  ),
                  FishPill(fish: account?.fish ?? 0),
                ],
              ),
              const SizedBox(height: MiroSpace.x4),
              ChestCard(
                chest: chest,
                unlocked: unlocked,
                left: left,
                busy: _busy,
                onOpen: () => _run(
                  () => ref.read(chestProvider.notifier).open(),
                  'chest.failed',
                ),
              ),
              const SizedBox(height: MiroSpace.x5),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('challenges.today'),
                      style: MiroText.h3,
                    ),
                  ),
                  Text(
                    context.tr('challenges.reset', args: {'n': hoursLeft}),
                    style: MiroText.label.copyWith(color: MiroColors.ink2),
                  ),
                ],
              ),
              const SizedBox(height: MiroSpace.x3),
              if (counters.hasError)
                MiroErrorView(
                  onRetry: () => ref.invalidate(questCountersProvider),
                )
              else
                for (final q in quests) ...[
                  QuestCard(quest: q, progress: questProgress(q, c)),
                  const SizedBox(height: 10),
                ],
              const SizedBox(height: MiroSpace.x2),
              WeeklyCard(roles: c.rolesThisWeek),
              const SizedBox(height: MiroSpace.x4),
              FreezeShop(
                owned: account?.streakFreezes ?? 0,
                enabled: chest.serverReady &&
                    !_busy &&
                    (account?.fish ?? 0) >= 100 &&
                    (account?.streakFreezes ?? 0) < 2,
                onBuy: () => _run(
                  () async {
                    await ref.read(challengeRepositoryProvider).buyFreeze();
                    ref.invalidate(accountProvider);
                    if (mounted) {
                      showMiroToast(
                          this.context, this.context.tr('freeze.bought'),);
                    }
                  },
                  'freeze.cannot',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
