import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:miro_app/core/game/streak.dart';
import 'package:miro_app/core/providers/data_providers.dart';
import 'package:miro_app/data/repositories/fake_phase5.dart';
import 'package:miro_app/data/repositories/fake_repositories.dart';
import 'package:miro_app/data/repositories/phase5_repositories.dart';
import 'package:miro_app/features/adventure/adventure_page.dart';
import 'package:miro_app/features/adventure/adventure_providers.dart';
import 'package:miro_app/features/adventure/mission_actions.dart';
import 'package:miro_app/shared/sheets/child_switcher_sheet.dart';
import 'package:miro_app/shared/sheets/streak_calendar_sheet.dart';

import '../../helpers/golden.dart';

/// Override data contoh mockup (Rafi, streak 12, Koki 2/5).
List<Override> adventureOverrides(
  FakeData data, {
  MemoryRepository? memory,
  ChallengeRepository? challenge,
}) =>
    [
      accountRepositoryProvider.overrideWithValue(FakeAccountRepository(data)),
      childRepositoryProvider.overrideWithValue(FakeChildRepository(data)),
      missionRepositoryProvider.overrideWithValue(FakeMissionRepository(data)),
      momentRepositoryProvider.overrideWithValue(FakeMomentRepository(data)),
      memoryRepositoryProvider
          .overrideWithValue(memory ?? FakeMemoryRepository(data)),
      challengeRepositoryProvider
          .overrideWithValue(challenge ?? FakeChallengeRepository(data)),
      progressRepositoryProvider
          .overrideWithValue(FakeProgressRepository(data)),
      clockProvider.overrideWithValue(() => data.now),
      hasUnreadNotificationsProvider.overrideWithValue(true),
      favoriteMissionIdsProvider.overrideWithValue(const {}),
      toggleFavoriteProvider.overrideWithValue((_) {}),
      selectedRoleProvider.overrideWith(_Chef.new),
    ];

class _Chef extends SelectedRoleNotifier {
  @override
  String? build() => 'chef';
}

/// Membuka sheet setelah frame pertama (untuk golden sheet).
class SheetHost extends StatefulWidget {
  const SheetHost({super.key, required this.open});

  final void Function(BuildContext context) open;

  @override
  State<SheetHost> createState() => _SheetHostState();
}

class _SheetHostState extends State<SheetHost> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.open(context));
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}

void main() {
  const dir = '../../goldens/adventure';

  goldenMatrix(
    '02-main',
    () => const AdventurePage(),
    goldensDir: dir,
    overrides: adventureOverrides(FakeData()),
  );
  goldenMatrix(
    '48-beranda-kosong',
    () => const AdventurePage(),
    goldensDir: dir,
    overrides: adventureOverrides(FakeData(newUser: true)),
  );

  final data = FakeData();
  goldenMatrix(
    '11-kalender-streak',
    () => SheetHost(
      open: (c) => showStreakCalendarSheet(
        c,
        data: StreakCalendarData(
          count: 12,
          record: 21,
          freezes: 1,
          today: DateTime.utc(2026, 11, 27),
          minutesLeft: 5,
          statusOf: (d) => d.day > 27
              ? DayStatus.future
              : d.day == 27
                  ? DayStatus.today
                  : d.day == 9
                      ? DayStatus.freeze
                      : d.day < 15 && d.day.isOdd
                          ? DayStatus.missed
                          : DayStatus.done,
        ),
        onPlay: () {},
      ),
    ),
    goldensDir: dir,
  );
  goldenMatrix(
    '19-ganti-anak',
    () => SheetHost(
      open: (c) => showChildSwitcherSheet(
        c,
        children: data.children,
        current: const ActiveChild('child-rafi'),
        onManage: () {},
        onAdd: () {},
      ),
    ),
    goldensDir: dir,
  );
  for (final (id, missionId) in [
    ('18-detail-misi', 'chef_3'),
    ('47-misi-puncak', 'chef_5'),
  ]) {
    goldenMatrix(
      id,
      () => _DetailHost(missionId: missionId),
      goldensDir: dir,
      overrides: adventureOverrides(FakeData()),
    );
  }
}

/// Membuka detail misi [missionId] dari timeline Koki seperti di Beranda.
class _DetailHost extends ConsumerStatefulWidget {
  const _DetailHost({required this.missionId});

  final String missionId;

  @override
  ConsumerState<_DetailHost> createState() => _DetailHostState();
}

class _DetailHostState extends ConsumerState<_DetailHost> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final t = await ref.read(roleTimelineProvider('chef').future);
      if (!mounted) return;
      final row = t.rows.firstWhere((r) => r.mission.id == widget.missionId);
      await openMissionDetail(context, ref, row: row, timeline: t);
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}
