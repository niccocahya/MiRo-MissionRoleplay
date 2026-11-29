import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miro_app/core/providers/data_providers.dart';
import 'package:miro_app/data/models/models.dart';
import 'package:miro_app/data/repositories/fake_repositories.dart';
import 'package:miro_app/data/repositories/repositories.dart';
import 'package:miro_app/data/repositories/supabase_repositories.dart';
import 'package:shared_preferences/shared_preferences.dart';

MissionRunInput _run(
  FakeData data, {
  required String id,
  required List<String> kids,
  int photos = 1,
}) {
  final mission = kDemoMissions.firstWhere((m) => m.id == 'chef_3');
  return MissionRunInput(
    runId: id,
    mission: mission,
    childIds: kids,
    startedAt: data.now.subtract(const Duration(minutes: 20)),
    completedAt: data.now,
    photoCount: photos,
  );
}

void main() {
  group('FakeMissionRepository (data mockup)', () {
    test(
        'Rafi + Nara main Bola Biskuit: target tercapai, streak 12 → 13 (layar 05)',
        () async {
      final data = FakeData();
      final repo = FakeMissionRepository(data);
      final r = await repo.previewMissionRun(
        _run(data, id: 'run-1', kids: ['child-rafi', 'child-nara']),
      );
      expect(r.streakBefore.count, 12);
      expect(r.streakBefore.todayMinutes, 10);
      expect(r.streakAfter.count, 13);
      expect(r.goalMetNow, isTrue);
      // Rafi belum main hari ini: 20 + foto 5 + pertama 5 = 30.
      // Nara sudah main hari ini: 20 + foto 5 = 25.
      expect(r.participants.map((p) => p.xp.total), [30, 25]);
      expect(repo.savedRuns, 0); // preview tidak menulis
    });

    test('completeMissionRun idempoten berdasarkan runId (QA §5)', () async {
      final data = FakeData();
      final repo = FakeMissionRepository(data);
      final input = _run(data, id: 'run-1', kids: ['child-rafi']);
      final first = await repo.completeMissionRun(input);
      final second = await repo.completeMissionRun(input);
      expect(identical(first, second), isTrue);
      expect(repo.savedRuns, 1);
      final rafi = data.children.firstWhere((c) => c.id == 'child-rafi');
      expect(
        rafi.totalXp,
        (await FakeChildRepository(FakeData()).children()).first.totalXp + 30,
      );
    });

    test('mengulang misi yang sudah selesai: replay tanpa XP', () async {
      final data = FakeData();
      final repo = FakeMissionRepository(data);
      final input = MissionRunInput(
        runId: 'r',
        mission: kDemoMissions.firstWhere((m) => m.id == 'chef_1'),
        childIds: const ['child-rafi'],
        startedAt: data.now,
        completedAt: data.now,
      );
      final r = await repo.previewMissionRun(input);
      expect(r.participants.single.isReplay, isTrue);
      expect(r.xpShown, 0);
    });

    test('peran dan urutan misi, Misi Puncak terakhir', () async {
      final repo = FakeMissionRepository(FakeData());
      expect((await repo.roles()).map((r) => r.id), contains('chef'));
      final chef = await repo.missionsForRole('chef');
      expect(chef.last.isCapstone, isTrue);
      expect(
        (await repo.completedMissionIds(['child-rafi']))['child-rafi'],
        {'chef_1', 'chef_2'},
      );
    });

    test('akun dan target harian', () async {
      final data = FakeData();
      final repo = FakeAccountRepository(data);
      await repo.setDailyGoal(30);
      await repo.setAccountType(AccountType.teacher);
      await repo.setHonorific('Ayah');
      final a = (await repo.currentAccount())!;
      expect(a.dailyGoalMinutes, 30);
      expect(a.isTeacher, isTrue);
      expect(a.honorific, 'Ayah');
    });
  });

  group('orderMissions (H8)', () {
    MissionData m(String id, {bool capstone = false}) => MissionData(
          id: id,
          roleId: 'chef',
          titleId: id,
          titleEn: id,
          isCapstone: capstone,
        );

    test('urutan alami id dan misi terakhir = Puncak jika belum ada kolom', () {
      final out = orderMissions([m('chef_10'), m('chef_2'), m('chef_1')]);
      expect(out.map((e) => e.id), ['chef_1', 'chef_2', 'chef_10']);
      expect(out.last.isCapstone, isTrue);
      expect(out.first.isCapstone, isFalse);
    });

    test('kolom is_capstone dari data dihormati', () {
      final out = orderMissions([m('chef_1', capstone: true), m('chef_2')]);
      expect(out.first.isCapstone, isTrue);
      expect(out.last.isCapstone, isFalse);
      expect(orderMissions(const []), isEmpty);
    });
  });

  group('data produksi nyata (id uuid, urutan dari gambar langkah)', () {
    Map<String, dynamic> row(String id, String img, {bool active = true}) => {
          'id': id,
          'role_id': 'chef',
          'title_id': id,
          'is_active': active,
          'duration_minutes': null,
          'general_tips_id': ['Cuci tangan dahulu'],
          'steps_id': [
            {
              'image_url': img,
              'step_number': 1,
              'instructions': ['Hancurkan biskuit'],
            },
          ],
        };

    test('urut M1 sampai M4, misi nonaktif disembunyikan', () {
      final out = orderMissions([
        MissionData.fromJson(row('d7c1-uuid', 'CHEF/M3_1.PNG')),
        MissionData.fromJson(row('0aa2-uuid', 'CHEF/M1_1.PNG')),
        MissionData.fromJson(row('ff00-uuid', 'CHEF/M2_1.PNG', active: false)),
        MissionData.fromJson(row('9b11-uuid', 'CHEF/M4_1.PNG')),
      ]);
      expect(out.map((m) => m.id), ['0aa2-uuid', 'd7c1-uuid', '9b11-uuid']);
      expect(out.last.isCapstone, isTrue);
      expect(out.first.durationMinutes, 10);
      expect(out.first.tip('id'), 'Cuci tangan dahulu');
    });

    test('kandidat URL gambar langkah: asli, .jpg, .PNG.jpg', () {
      String pub(String p) => 'https://x/storage/mission-assets/$p';
      expect(missionImageCandidates('CHEF/M1_2.PNG', pub), [
        pub('CHEF/M1_2.PNG'),
        pub('CHEF/M1_2.jpg'),
        pub('CHEF/M1_2.PNG.jpg'),
      ]);
      expect(
          missionImageCandidates('https://a/b.png', pub), ['https://a/b.png'],);
      expect(missionImageCandidates(null, pub), isEmpty);
    });
  });

  group('activeProfileProvider', () {
    ProviderContainer container(FakeData data) => ProviderContainer(
          overrides: [
            childRepositoryProvider
                .overrideWithValue(FakeChildRepository(data)),
            accountRepositoryProvider
                .overrideWithValue(FakeAccountRepository(data)),
          ],
        );

    test('default anak pertama, lalu Semua anak tersimpan', () async {
      SharedPreferences.setMockInitialValues({});
      final c = container(FakeData());
      addTearDown(c.dispose);
      expect(
        await c.read(activeProfileProvider.future),
        const ActiveChild('child-rafi'),
      );
      await c.read(activeProfileProvider.notifier).select(const AllChildren());
      expect((await c.read(activeChildrenProvider.future)).length, 3);
      final c2 = container(FakeData());
      addTearDown(c2.dispose);
      expect(await c2.read(activeProfileProvider.future), const AllChildren());
    });

    test('anak tersimpan yang sudah dihapus kembali ke anak pertama', () async {
      SharedPreferences.setMockInitialValues({'active_profile': 'anak-hilang'});
      final c = container(FakeData());
      addTearDown(c.dispose);
      expect(
        await c.read(activeProfileProvider.future),
        const ActiveChild('child-rafi'),
      );
    });

    test('tanpa anak = null', () async {
      SharedPreferences.setMockInitialValues({});
      final c = container(FakeData(withChildren: false));
      addTearDown(c.dispose);
      expect(await c.read(activeProfileProvider.future), isNull);
      expect(await c.read(activeChildrenProvider.future), isEmpty);
    });
  });
}
