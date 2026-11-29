import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miro_app/core/l10n/tr.dart';
import 'package:miro_app/core/providers/data_providers.dart';
import 'package:miro_app/core/router/app_router.dart';
import 'package:miro_app/core/router/routes.dart';
import 'package:miro_app/core/services/image_service.dart';
import 'package:miro_app/core/services/step_reader.dart';
import 'package:miro_app/core/theme/miro_theme.dart';
import 'package:miro_app/data/repositories/auth_repository.dart';
import 'package:miro_app/data/repositories/fake_phase5.dart';
import 'package:miro_app/data/repositories/fake_repositories.dart';
import 'package:miro_app/features/adventure/adventure_providers.dart';
import 'package:miro_app/features/adventure/mission_actions.dart';
import 'package:miro_app/features/mission/mission_run_controller.dart';
import 'package:miro_app/features/setup/setup_draft.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakePhotos implements ImageService {
  @override
  Future<PhotoPick?> pick({required bool camera}) async =>
      PhotoReady(Uint8List.fromList(List.filled(64, 7)));
}

class _SilentReader implements StepReader {
  final spoken = <String>[];

  @override
  Future<void> speak(String text, {required String lang}) async =>
      spoken.add(text);

  @override
  Future<void> stop() async {}
}

class _Env {
  _Env()
      : data = FakeData(),
        reader = _SilentReader() {
    missions = FakeMissionRepository(data);
    moments = FakeMomentRepository(data);
  }

  final FakeData data;
  final _SilentReader reader;
  late final FakeMissionRepository missions;
  late final FakeMomentRepository moments;
}

/// Alur 2 dan 3 (CODE_QUALITY §4) dengan router aplikasi sungguhan.
Future<_Env> _pumpApp(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  tester.view
    ..physicalSize = const Size(390, 844) * 2
    ..devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final env = _Env();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(
          FakeAuthRepository(destination: AuthDestination.home),
        ),
        accountRepositoryProvider
            .overrideWithValue(FakeAccountRepository(env.data)),
        childRepositoryProvider
            .overrideWithValue(FakeChildRepository(env.data)),
        missionRepositoryProvider.overrideWithValue(env.missions),
        momentRepositoryProvider.overrideWithValue(env.moments),
        memoryRepositoryProvider
            .overrideWithValue(FakeMemoryRepository(env.data)),
        challengeRepositoryProvider
            .overrideWithValue(FakeChallengeRepository(env.data)),
        progressRepositoryProvider
            .overrideWithValue(FakeProgressRepository(env.data)),
        clockProvider.overrideWithValue(() => env.data.now),
        hasUnreadNotificationsProvider.overrideWithValue(false),
        favoriteMissionIdsProvider.overrideWithValue(const {}),
        toggleFavoriteProvider.overrideWithValue((_) {}),
        imageServiceProvider.overrideWithValue(_FakePhotos()),
        stepReaderProvider.overrideWithValue(env.reader),
      ],
      child: MaterialApp.router(
        theme: MiroTheme.light,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: MiroLocaleScope(lang: 'id', child: child!),
        ),
      ),
    ),
  );
  router.go(Routes.adventure);
  await tester.pumpAndSettle();
  return env;
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String text) =>
    _tap(tester, find.text(text).last);

void main() {
  testWidgets('alur 2: misi lengkap dua anak sampai Beranda', (tester) async {
    final env = await _pumpApp(tester);

    // 02 → 18: buka detail dari kartu aktif, lalu mulai dari sheet.
    expect(find.text('12'), findsOneWidget); // streak
    await _tapText(tester, 'Membuat Bola Biskuit');
    expect(find.text('Yang dibutuhkan'), findsOneWidget);
    await _tapText(tester, 'MULAI MISI');

    // 03: default anak aktif (Rafi), tambah Nara.
    expect(find.text('Siapa yang ikut main?'), findsOneWidget);
    expect(find.text('MULAI DENGAN RAFI'), findsOneWidget);
    await _tapText(tester, 'Nara');
    expect(find.text('2 dari 3 anak dipilih'), findsOneWidget);
    await _tapText(tester, 'MULAI DENGAN 2 ANAK');

    // 04: tiga langkah, TTS, bahan dicentang.
    expect(find.text('Langkah 1 dari 3'), findsOneWidget);
    await _tap(tester, find.bySemanticsLabel('Bacakan langkah ini'));
    expect(env.reader.spoken.single, contains('Cuci tangan'));
    await _tapText(tester, 'Biskuit kering');
    expect(find.text('1 dari 4 siap'), findsOneWidget);
    await _tapText(tester, 'SUDAH!');
    await _tapText(tester, 'SUDAH!');
    await _tapText(tester, 'SUDAH! SELESAIKAN MISI');

    // 07: satu foto dari galeri.
    expect(find.text('Abadikan momen ini?'), findsOneWidget);
    await _tap(tester, find.bySemanticsLabel('Tambah').first);
    await _tapText(tester, 'Galeri');
    expect(
      find.text('1 dari 3 foto. Ketuk foto untuk menghapus.'),
      findsOneWidget,
    );
    await _tapText(tester, 'SIMPAN');

    // 05: belum tersimpan, XP Rafi 20 + foto 5 + misi pertama hari ini 5.
    expect(find.text('Misi selesai!'), findsOneWidget);
    expect(find.text('+30'), findsOneWidget);
    expect(env.missions.savedRuns, 0);
    await _tapText(tester, 'LANJUT');

    // 08: isi perasaan lalu simpan → sesi tersimpan sekali.
    expect(find.text('Bagaimana misinya?'), findsOneWidget);
    await _tap(tester, find.bySemanticsLabel('Seru banget').first);
    await _tapText(tester, 'SIMPAN');
    expect(env.missions.savedRuns, 1);
    expect(env.moments.photosByRun.values.single, 1);
    expect(env.moments.reflections.values.single.parentFeeling, 4);

    // 21: Nara naik ke level 4 → 31: Rafi dapat Koki Rajin → 02.
    expect(find.text('Nara naik level!'), findsOneWidget);
    await _tapText(tester, 'LANJUT');
    expect(find.text('Koki Rajin'), findsOneWidget);
    await _tapText(tester, 'LANJUT');
    expect(find.text('Pilih peran'), findsOneWidget);
    expect(env.data.completed['child-nara'], contains('chef_3'));
    expect(await MissionRunController.loadSaved(), isNull);
  });

  testWidgets('alur 3: keluar misi di tengah tidak menyimpan apa pun', (
    tester,
  ) async {
    final env = await _pumpApp(tester);
    await _tapText(tester, 'MULAI MISI');
    await _tapText(tester, 'MULAI DENGAN RAFI');
    await _tapText(tester, 'SUDAH!');
    expect(find.text('Langkah 2 dari 3'), findsOneWidget);

    // 33: tombol X → konfirmasi; "LANJUT MAIN" menutup sheet.
    await _tap(tester, find.bySemanticsLabel('Keluar dari misi'));
    expect(find.text('Yakin mau berhenti?'), findsOneWidget);
    await _tapText(tester, 'LANJUT MAIN');
    expect(find.text('Langkah 2 dari 3'), findsOneWidget);

    await _tap(tester, find.bySemanticsLabel('Keluar dari misi'));
    await _tapText(tester, 'BERHENTI');
    expect(find.text('Pilih peran'), findsOneWidget);
    expect(env.missions.savedRuns, 0);
    expect(await MissionRunController.loadSaved(), isNull);
  });
}
