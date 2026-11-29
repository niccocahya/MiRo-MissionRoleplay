import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miro_app/core/providers/data_providers.dart';
import 'package:miro_app/data/offline/offline_queue.dart';
import 'package:miro_app/data/repositories/fake_repositories.dart';
import 'package:miro_app/data/repositories/repositories.dart';
import 'package:miro_app/features/mission/mission_run_controller.dart';
import 'package:miro_app/features/mission/offline_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Repository misi yang bisa "offline".
class _FlakyMissions extends FakeMissionRepository {
  _FlakyMissions(super.data);

  bool offline = true;

  @override
  Future<MissionRunResult> completeMissionRun(MissionRunInput input) {
    if (offline) throw const AppException(AppErrorCode.offline);
    return super.completeMissionRun(input);
  }
}

void main() {
  test('offline: sesi masuk antrean, lalu tersinkron sekali saat online',
      () async {
    SharedPreferences.setMockInitialValues({});
    final data = FakeData();
    final missions = _FlakyMissions(data);
    final moments = FakeMomentRepository(data);
    final queue = MemoryOfflineQueue();
    final c = ProviderContainer(
      overrides: [
        accountRepositoryProvider
            .overrideWithValue(FakeAccountRepository(data)),
        childRepositoryProvider.overrideWithValue(FakeChildRepository(data)),
        missionRepositoryProvider.overrideWithValue(missions),
        momentRepositoryProvider.overrideWithValue(moments),
        clockProvider.overrideWithValue(() => data.now),
        offlineQueueProvider.overrideWithValue(queue),
      ],
    );
    addTearDown(c.dispose);

    final ctl = c.read(missionRunProvider.notifier);
    ctl.start(
      kDemoMissions.firstWhere((m) => m.id == 'chef_3'),
      ['child-nara'],
    );
    ctl.finishSteps();
    ctl.addPhoto(Uint8List.fromList([1, 2, 3]));
    ctl.setReflection(const RunReflection(parentFeeling: 4, note: 'Seru'));

    // Gagal karena offline: tidak melempar error, masuk antrean.
    await ctl.commit();
    expect(c.read(missionRunProvider)!.queuedOffline, isTrue);
    expect(queue.runs, hasLength(1));
    expect(c.read(offlineSyncProvider).offline, isTrue);
    expect(missions.savedRuns, 0);

    // Masih offline: tetap di antrean, percobaan bertambah.
    expect(await c.read(offlineSyncProvider.notifier).syncNow(), isFalse);
    expect(queue.runs.single.attempts, 1);

    // Online: tersimpan sekali, foto dan refleksi ikut, antrean kosong.
    missions.offline = false;
    expect(await c.read(offlineSyncProvider.notifier).syncNow(), isTrue);
    expect(missions.savedRuns, 1);
    expect(moments.photosByRun.values.single, 1);
    expect(moments.reflections.values.single.note, 'Seru');
    expect(queue.runs, isEmpty);
    expect(c.read(offlineSyncProvider).offline, isFalse);

    // Diulang: tidak ada yang tersimpan dua kali.
    await c.read(offlineSyncProvider.notifier).syncNow();
    expect(missions.savedRuns, 1);
  });

  test('PendingRun data rusak dibuang', () {
    expect(PendingRun.fromJson({'run_id': 1}), isNull);
    expect(PendingRun.fromJson(null), isNull);
  });
}
