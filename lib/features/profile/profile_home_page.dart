import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/game/week_summary.dart';
import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../core/utils/miro_date.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/miro_avatar.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_icon_button.dart';
import '../../shared/widgets/miro_text_link.dart';
import '../adventure/adventure_providers.dart';
import 'widgets/profile_cards.dart';

/// Ringkasan main bersama untuk Profil.
final playSummaryProvider = FutureProvider<PlaySummary>((ref) async {
  final acts = await ref.watch(missionRepositoryProvider).streakActivities();
  final today = MiroDate.dayOf(ref.watch(clockProvider)());
  return playSummary(
    activities: acts,
    today: today,
    weekStart: MiroDate.weekStart(today),
    dayOf: MiroDate.dayOf,
  );
});

/// Profil (HANDOFF 6): sapaan + Ubah profil + Pengaturan, kartu krem jam
/// main bulan ini, batang minggu ini, daftar anak (buka Perkembangan).
class ProfileHomePage extends ConsumerWidget {
  const ProfileHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(accountProvider).value;
    final kids = ref.watch(childrenProvider).value ?? const <ChildProfile>[];
    final summary = ref.watch(playSummaryProvider);
    final streak = ref.watch(streakViewProvider).value?.state.count ?? 0;
    final who = [account?.honorific, account?.name]
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .join(' ');
    final initial = (account?.name ?? '').isEmpty
        ? ''
        : account!.name.characters.first.toUpperCase();

    return Scaffold(
      backgroundColor: MiroColors.app,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(accountProvider);
            ref.invalidate(childrenProvider);
            ref.invalidate(playSummaryProvider);
            await ref.read(playSummaryProvider.future);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, MiroSpace.x8),
            children: [
              Row(
                children: [
                  MiroAvatar(
                    size: 72,
                    initial: initial,
                    background: MiroColors.coral100,
                    ring: MiroColors.coral200,
                  ),
                  const SizedBox(width: MiroSpace.x4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(who, style: MiroText.h2),
                        const SizedBox(height: 6),
                        MiroButton(
                          label: context.tr('profile.edit'),
                          variant: MiroButtonVariant.secondary,
                          size: MiroButtonSize.s,
                          expand: false,
                          onPressed: () => context.push(Routes.editProfile),
                        ),
                      ],
                    ),
                  ),
                  MiroIconButton(
                    icon: PhosphorIcons.gear(PhosphorIconsStyle.bold),
                    label: context.tr('profile.settings'),
                    onPressed: () => context.push(Routes.settings),
                  ),
                ],
              ),
              const SizedBox(height: MiroSpace.x5),
              switch (summary) {
                AsyncData(:final value) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ProfileMonthCard(
                        summary: value,
                        streak: streak,
                        kids: kids.length,
                      ),
                      const SizedBox(height: MiroSpace.x4),
                      ProfileWeekCard(summary: value),
                    ],
                  ),
                AsyncError() => MiroErrorView(
                    onRetry: () => ref.invalidate(playSummaryProvider),
                  ),
                _ => const MiroSkeleton(height: 220, radius: MiroRadius.xl),
              },
              const SizedBox(height: MiroSpace.x6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('profile.children'),
                      style: MiroText.h3,
                    ),
                  ),
                  MiroTextLink(
                    label: context.tr('profile.manage'),
                    tone: MiroTextLinkTone.sky,
                    onPressed: () => context.push(Routes.children),
                  ),
                ],
              ),
              const SizedBox(height: MiroSpace.x3),
              for (final k in kids) ...[
                ProfileChildCard(child: k),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
