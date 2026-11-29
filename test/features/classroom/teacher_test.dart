import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miro_app/core/l10n/tr.dart';
import 'package:miro_app/core/providers/data_providers.dart';
import 'package:miro_app/core/router/app_router.dart';
import 'package:miro_app/core/router/routes.dart';
import 'package:miro_app/core/services/face_blur_service.dart';
import 'package:miro_app/core/services/image_service.dart';
import 'package:miro_app/core/services/step_reader.dart';
import 'package:miro_app/core/theme/miro_theme.dart';
import 'package:miro_app/data/repositories/auth_repository.dart';
import 'package:miro_app/data/repositories/class_repository.dart';
import 'package:miro_app/data/repositories/fake_repositories.dart';
import 'package:miro_app/features/adventure/adventure_page.dart';
import 'package:miro_app/features/classroom/class_start_page.dart';
import 'package:miro_app/features/classroom/class_stats_page.dart';
import 'package:miro_app/features/mission/capture_page.dart';
import 'package:miro_app/features/mission/mission_run_controller.dart';
import 'package:miro_app/features/setup/class_setup_page.dart';
import 'package:miro_app/features/setup/setup_draft.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/golden.dart';
import '../profile/phase6_golden_test.dart' show phase6Overrides;

class FakeBlur implements FaceBlurService {
  int calls = 0;
  @override
  Future<BlurResult> blurFaces(Uint8List jpeg) async {
    calls++;
    return BlurResult(bytes: jpeg, faces: 2);
  }

  @override
  Future<Uint8List> blurAll(Uint8List jpeg) async => jpeg;
}

class _Photos implements ImageService {
  @override
  Future<PhotoPick?> pick({required bool camera}) async =>
      PhotoReady(File('assets/images/penguin_cooking1.png').readAsBytesSync());
}

class _Silent implements StepReader {
  @override
  Future<void> speak(String text, {required String lang}) async {}
  @override
  Future<void> stop() async {}
}

List<Override> teacherOverrides({
  FakeClassRepository? classes,
  FakeBlur? blur,
}) =>
    [
      ...phase6Overrides(FakeData(teacher: true, withChildren: false)),
      classRepositoryProvider
          .overrideWithValue(classes ?? FakeClassRepository()),
      faceBlurServiceProvider.overrideWithValue(blur ?? FakeBlur()),
      imageServiceProvider.overrideWithValue(_Photos()),
      stepReaderProvider.overrideWithValue(_Silent()),
    ];

class _ClassRun extends MissionRunController {
  @override
  MissionRunDraft? build() => MissionRunDraft(
        runId: '00000000-0000-4000-8000-0000000000c9',
        mission: kDemoMissions.firstWhere((m) => m.id == 'chef_3'),
        childIds: const [],
        startedAt: DateTime.utc(2026, 11, 27, 4),
        completedAt: DateTime.utc(2026, 11, 27, 5),
        classroomId: 'class-melati',
        attendees: 21,
      );
}

void main() {
  const dir = '../../goldens/classroom';
  final screens = <String, (Widget Function(), List<Override>)>{
    '29-setup-kelas': (() => const ClassSetupPage(), teacherOverrides()),
    '12-beranda-guru': (() => const AdventurePage(), teacherOverrides()),
    '13-mulai-di-kelas': (
      () => ClassStartPage(
            mission: kDemoMissions.firstWhere((m) => m.id == 'chef_3'),
          ),
      teacherOverrides(),
    ),
    '51-abadikan-guru': (
      () => const CapturePage(),
      [...teacherOverrides(), missionRunProvider.overrideWith(_ClassRun.new)],
    ),
    '30-statistik-kelas': (() => const ClassStatsPage(), teacherOverrides()),
    '53-statistik-kosong': (
      () => const ClassStatsPage(),
      teacherOverrides(classes: FakeClassRepository(sessions: 1)),
    ),
  };
  for (final e in screens.entries) {
    goldenMatrix(e.key, e.value.$1, goldensDir: dir, overrides: e.value.$2);
  }

  testWidgets('alur 4: Guru memulai misi di kelas sampai Beranda',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view
      ..physicalSize = const Size(390, 844) * 2
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final classes = FakeClassRepository();
    final blur = FakeBlur();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...teacherOverrides(classes: classes, blur: blur),
          authRepositoryProvider.overrideWithValue(
            FakeAuthRepository(destination: AuthDestination.home),
          ),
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
    expect(find.text('TK B Melati'), findsOneWidget);

    Future<void> tap(String t) async {
      final f = find.text(t).last;
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    // 12 → 13: jumlah hadir default perkiraan kelas, tanpa nama siswa.
    await tap('MULAI DI KELAS');
    expect(find.text('Berapa siswa yang hadir?'), findsOneWidget);
    await tap('MULAI DENGAN 24 SISWA');

    // 04: 3 langkah.
    await tap('SUDAH!');
    await tap('SUDAH!');
    await tap('SUDAH! SELESAIKAN MISI');

    // 51: buram wajah aktif bawaan; foto diproses sebelum masuk draf.
    expect(find.text('Abadikan karya kelas'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Tambah').first);
    await tester.pumpAndSettle();
    await tap('Galeri');
    expect(blur.calls, 1);
    expect(find.text('Wajah diburamkan'), findsOneWidget);
    await tap('SIMPAN KE MEMORI KELAS');

    // 05 → 08 → simpan → Beranda.
    expect(find.text('TK B Melati hebat hari ini!'), findsOneWidget);
    expect(find.text('24 siswa'), findsOneWidget);
    await tap('LANJUT');
    expect(find.text('Perasaan anak'), findsNothing);
    await tap('SIMPAN');
    expect(classes.completed.single.attendees, 24);
    expect(classes.completed.single.photoCount, 1);
    expect(find.text('Pilih peran'), findsOneWidget);
  });
}
