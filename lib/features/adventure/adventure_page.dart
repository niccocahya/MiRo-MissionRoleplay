import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/l10n/tr.dart';
import '../../core/providers/child_provider.dart';
import '../../core/providers/data_providers.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/models/models.dart';
import '../../shared/sheets/child_switcher_sheet.dart';
import '../../shared/sheets/class_switcher_sheet.dart';
import '../classroom/teacher_home.dart';
import '../../shared/sheets/streak_calendar_sheet.dart';
import '../../shared/widgets/adventure/streak_card.dart';
import '../../shared/widgets/kid_avatar.dart';
import '../../shared/widgets/layout/miro_nav.dart';
import '../../shared/widgets/mascot/mascot.dart';
import '../../shared/widgets/miro_avatar.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_text_link.dart';
import '../mission/offline_sync.dart';
import 'adventure_providers.dart';
import 'resume_prompt.dart';
import 'widgets/role_section.dart';
import '../profile/add_child.dart';

/// Beranda: peran dan misi (HANDOFF 2) + pengguna baru (48).
class AdventurePage extends ConsumerStatefulWidget {
  const AdventurePage({super.key});

  @override
  ConsumerState<AdventurePage> createState() => _AdventurePageState();
}

class _AdventurePageState extends ConsumerState<AdventurePage> {
  bool _checkedOnce = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      offerResume(context, ref);
      ref.read(offlineSyncProvider.notifier).syncNow();
    });
  }

  /// Layar 45 sekali per kejadian (HANDOFF 13f aturan pemicu).
  Future<void> _checkBroken(StreakView v) async {
    if (_checkedOnce) return;
    _checkedOnce = true;
    final broken = v.state.brokenOn;
    if (broken == null || v.freezes > 0 || v.brokenCount == 0) return;
    final prefs = await SharedPreferences.getInstance();
    final key = broken.toIso8601String();
    if (prefs.getString('streak_break_seen') == key) return;
    await prefs.setString('streak_break_seen', key);
    if (mounted) context.push(Routes.streakRestart, extra: v);
  }

  Future<void> _switchProfile(List<ChildProfile> kids, Account? account) async {
    final current = ref.read(activeProfileProvider).value;
    final limit = account?.plan == Plan.family ? 5 : 1;
    final picked = await showChildSwitcherSheet(
      context,
      children: kids,
      current: current,
      onManage: () => context.go(Routes.profile),
      onAdd: kids.length < limit ? () => openAddChild(context, ref) : null,
    );
    if (picked == null) return;
    await ref.read(activeProfileProvider.notifier).select(picked);
    // Layar lama (Profil, notifikasi) masih membaca anak terpilih lama.
    if (picked is ActiveChild) {
      await ref.read(selectedChildIdProvider.notifier).setId(picked.childId);
    }
  }

  void _openCalendar(StreakView v) => showStreakCalendarSheet(
        context,
        data: StreakCalendarData(
          count: v.state.count,
          record: v.record,
          freezes: v.freezes,
          today: v.today,
          minutesLeft: v.state.minutesLeft,
          statusOf: v.statusOf,
        ),
        onPlay: () {},
      );

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(accountProvider).value;
    final kids = ref.watch(childrenProvider);
    final active = ref.watch(activeChildrenProvider).value ?? const [];
    final profile = ref.watch(activeProfileProvider).value;
    final streak = ref.watch(streakViewProvider);
    final progress = ref.watch(missionProgressProvider).value;
    final roles = ref.watch(rolesProvider);

    ref.listen(streakViewProvider, (_, next) {
      if (next case AsyncData(:final value)) _checkBroken(value);
    });

    final allKids = kids.value ?? const <ChildProfile>[];
    final teacher = account?.isTeacher ?? false;
    final classState = teacher ? ref.watch(classesProvider).value : null;
    final klass = teacher ? ref.watch(activeClassProvider).value : null;
    final name = teacher
        ? (klass?.name ?? '')
        : profile is AllChildren
            ? context.tr('home.allChildren')
            : (active.isEmpty ? '' : active.first.name);
    final avatar = teacher
        ? ClassBadge(colorIndex: klass?.colorIndex ?? 0, size: 36)
        : profile is AllChildren
            ? AvatarStack(
                size: 30,
                avatars: [
                  for (final k in active.take(2))
                    KidAvatar(child: k, size: 30, border: true),
                ],
              )
            : active.isEmpty
                ? const MiroAvatar(size: 36)
                : KidAvatar(child: active.first, size: 36);

    Widget body;
    if (teacher && classState != null && klass == null) {
      body = ListView(
        padding: const EdgeInsets.only(bottom: MiroSpace.x8),
        children: [
          const SizedBox(height: MiroSpace.x3),
          TeacherNoClass(serverReady: classState.serverReady),
          if (!classState.serverReady && roles.hasValue) ...[
            const SizedBox(height: MiroSpace.x5),
            RoleSection(roles: roles.value!, newUser: false),
          ],
        ],
      );
    } else if (!teacher && kids.hasError) {
      body = MiroErrorView(onRetry: () => refreshAdventure(ref));
    } else if (!teacher && kids.hasValue && allKids.isEmpty) {
      body = MiroEmptyState(
        illustration: const MascotImage(pose: MascotPose.wave, height: 140),
        title: context.tr('home.noChildTitle'),
        body: context.tr('home.noChildBody'),
        actionLabel: context.tr('home.noChildCta'),
        onAction: () => context.go(Routes.setupChild),
      );
    } else {
      final newUser = (progress?.isNewUser ?? false) &&
          (streak.value?.state.count ?? 0) == 0;
      body = RefreshIndicator(
        onRefresh: () async {
          await ref.read(offlineSyncProvider.notifier).syncNow();
          refreshAdventure(ref);
          await ref.read(streakViewProvider.future);
        },
        child: ListView(
          padding: const EdgeInsets.only(bottom: MiroSpace.x8),
          children: [
            const SizedBox(height: 6),
            if (ref.watch(offlineSyncProvider).pending > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, MiroSpace.x3),
                child: MiroBanner(
                  icon: PhosphorIcons.cloudArrowUp(PhosphorIconsStyle.bold),
                  message: context.tr(
                    'offline.pending',
                    args: {'n': ref.watch(offlineSyncProvider).pending},
                  ),
                  action: MiroTextLink(
                    label: context.tr('offline.retry'),
                    tone: MiroTextLinkTone.sky,
                    onPressed: () =>
                        ref.read(offlineSyncProvider.notifier).syncNow(),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: MiroSpace.x5),
              child: switch (streak) {
                AsyncData(:final value) => newUser
                    ? NewUserStreakCard(
                        childName: active.isEmpty ? '' : active.first.name,
                        week: value.state.week,
                        onTap: () => _openCalendar(value),
                      )
                    : StreakCard(
                        streak: value.state,
                        record: value.record,
                        who: account?.honorific,
                        todayMissions: value.todayMissions,
                        onTap: () => _openCalendar(value),
                      ),
                AsyncError() => const SizedBox.shrink(),
                _ => const MiroSkeleton(height: 190, radius: MiroRadius.xxl),
              },
            ),
            if (klass != null) ...[
              const SizedBox(height: MiroSpace.x4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: MiroSpace.x5),
                child: TeacherClassHeader(classroom: klass),
              ),
            ],
            const SizedBox(height: MiroSpace.x5),
            switch (roles) {
              AsyncData(:final value) =>
                RoleSection(roles: value, newUser: newUser),
              AsyncError() => MiroErrorView(
                  onRetry: () => ref.invalidate(rolesProvider),
                ),
              _ => const Padding(
                  padding: EdgeInsets.symmetric(horizontal: MiroSpace.x5),
                  child: MiroSkeleton(height: 96),
                ),
            },
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: MiroColors.app,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            MiroTopBar(
              profileName: name,
              profileAvatar: avatar,
              fish: account?.fish ?? 0,
              hasUnread: ref.watch(hasUnreadNotificationsProvider),
              onSwitchProfile: () => teacher
                  ? openClassSwitcher(context, ref)
                  : _switchProfile(allKids, account),
              onNotifications: () => context.push(Routes.notificationsList),
              onSearch: () => context.push(Routes.search),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}
