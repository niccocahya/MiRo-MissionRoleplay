import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miro_app/core/game/streak.dart';
import 'package:miro_app/data/repositories/fake_repositories.dart';
import 'package:miro_app/data/repositories/repositories.dart';
import 'package:miro_app/features/adventure/search_page.dart';
import 'package:miro_app/features/celebrate/level_up_page.dart';
import 'package:miro_app/features/celebrate/new_badge_page.dart';
import 'package:miro_app/features/celebrate/streak_restart_page.dart';
import 'package:miro_app/features/mission/capture_page.dart';
import 'package:miro_app/features/mission/done_page.dart';
import 'package:miro_app/features/mission/mission_run_controller.dart';
import 'package:miro_app/features/mission/offline_sync.dart';
import 'package:miro_app/features/mission/participants_page.dart';
import 'package:miro_app/features/mission/play_page.dart';
import 'package:miro_app/features/mission/reflect_page.dart';
import 'package:miro_app/shared/sheets/confirm_exit_sheet.dart';

import '../../helpers/golden.dart';
import '../adventure/adventure_golden_test.dart'
    show SheetHost, adventureOverrides;

/// Sesi contoh mockup: "Membuat Bola Biskuit" bersama Rafi dan Nara.
MissionRunDraft _draft({
  int step = 0,
  List<Uint8List> photos = const [],
  MissionRunResult? saved,
}) =>
    MissionRunDraft(
      runId: '00000000-0000-4000-8000-000000000001',
      mission: kDemoMissions.firstWhere((m) => m.id == 'chef_3'),
      childIds: const ['child-rafi', 'child-nara'],
      startedAt: FakeData().now.subtract(const Duration(minutes: 15)),
      completedAt: FakeData().now,
      step: step,
      toolsReady: const {0, 1},
      photos: photos,
      saved: saved,
    );

class _Preset extends MissionRunController {
  _Preset(this.draft);
  final MissionRunDraft draft;

  @override
  MissionRunDraft? build() => draft;
}

List<Override> _with(MissionRunDraft d) => [
      ...adventureOverrides(FakeData()),
      missionRunProvider.overrideWith(() => _Preset(d)),
    ];

/// Foto contoh: ilustrasi pinguin memasak dari aset app.
final _png = File('assets/images/penguin_cooking1.png').readAsBytesSync();

class _Offline extends OfflineSyncController {
  @override
  SyncState build() => const SyncState(offline: true, pending: 1);
}

Future<void> main() async {
  const dir = '../../goldens/mission';

  // Hasil tersimpan untuk 21 dan 31 dihitung dengan repository Fake.
  final data = FakeData();
  final saved = await FakeMissionRepository(data).completeMissionRun(
    _draft(photos: [_png]).input(hasReflection: true),
  );

  goldenMatrix(
    '03-peserta',
    () => ParticipantsPage(
      mission: kDemoMissions.firstWhere((m) => m.id == 'chef_3'),
    ),
    goldensDir: dir,
    overrides: adventureOverrides(FakeData()),
  );
  goldenMatrix(
    '04-misi',
    () => const PlayPage(),
    goldensDir: dir,
    overrides: _with(_draft()),
  );
  goldenMatrix(
    '33-konfirmasi-keluar',
    () => SheetHost(
      open: (c) =>
          showConfirmExitSheet(c, names: 'Rafi dan Nara', step: 2, total: 3),
    ),
    goldensDir: dir,
  );
  goldenMatrix(
    '07-abadikan',
    () => const CapturePage(),
    goldensDir: dir,
    overrides: _with(_draft(photos: [_png])),
  );
  goldenMatrix(
    '50-abadikan-offline',
    () => const CapturePage(),
    goldensDir: dir,
    overrides: [
      ..._with(_draft(photos: [_png])),
      offlineSyncProvider.overrideWith(_Offline.new),
    ],
  );
  goldenMatrix(
    '05-perayaan',
    () => const DonePage(),
    goldensDir: dir,
    overrides: _with(_draft(photos: [_png])),
  );
  goldenMatrix(
    '08-refleksi',
    () => const ReflectPage(),
    goldensDir: dir,
    overrides: _with(_draft(photos: [_png])),
  );
  goldenMatrix(
    '21-level-naik',
    () => const LevelUpPage(),
    goldensDir: dir,
    overrides: _with(_draft(saved: saved)),
  );
  goldenMatrix(
    '31-lencana-baru',
    () => const NewBadgePage(),
    goldensDir: dir,
    overrides: _with(_draft(saved: saved)),
  );
  goldenMatrix(
    '45-streak-putus',
    () => const StreakRestartPage(
      brokenCount: 12,
      week: [
        DayStatus.done,
        DayStatus.done,
        DayStatus.done,
        DayStatus.missed,
        DayStatus.today,
        DayStatus.future,
        DayStatus.future,
      ],
    ),
    goldensDir: dir,
  );
  goldenMatrix(
    'cari-misi',
    () => const SearchPage(),
    goldensDir: dir,
    overrides: adventureOverrides(FakeData()),
  );

  test('hasil contoh: Nara naik level, Rafi dapat Koki Rajin', () {
    expect(
      saved.participants.where((p) => p.leveledUp).single.childId,
      'child-nara',
    );
    expect(saved.badges['child-rafi']!.single.badgeId, 'chef_diligent');
  });
}
