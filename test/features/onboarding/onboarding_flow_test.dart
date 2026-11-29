import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:miro_app/core/l10n/tr.dart';
import 'package:miro_app/core/providers/data_providers.dart';
import 'package:miro_app/core/router/routes.dart';
import 'package:miro_app/core/theme/miro_theme.dart';
import 'package:miro_app/data/repositories/auth_repository.dart';
import 'package:miro_app/data/repositories/fake_repositories.dart';
import 'package:miro_app/features/onboarding/account_type_page.dart';
import 'package:miro_app/features/onboarding/auth_page.dart';
import 'package:miro_app/features/onboarding/language_page.dart';
import 'package:miro_app/features/onboarding/splash_page.dart';
import 'package:miro_app/features/setup/child_basic_page.dart';
import 'package:miro_app/features/setup/child_preferences_pages.dart';
import 'package:miro_app/features/setup/goal_and_notifications_pages.dart';
import 'package:miro_app/features/setup/notifications_permission_page.dart';
import 'package:miro_app/features/setup/more_children_page.dart';
import 'package:miro_app/features/setup/setup_draft.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Alur 1 (CODE_QUALITY §4) dengan repository Fake: 14 → 23 → 01 → 15 → 16
/// → 24 → 25 → 26 → 27 → 17 → 28 → Beranda. Plus akun lama (H11).
GoRouter _router() => GoRouter(
      initialLocation: Routes.splash,
      routes: [
        GoRoute(path: Routes.splash, builder: (_, __) => const SplashPage()),
        GoRoute(
          path: Routes.language,
          builder: (_, __) => const LanguagePage(),
        ),
        GoRoute(
          path: Routes.accountType,
          builder: (_, __) => const AccountTypePage(),
        ),
        GoRoute(path: Routes.auth, builder: (_, __) => const AuthPage()),
        GoRoute(
          path: Routes.setupChild,
          builder: (_, __) => const ChildBasicPage(),
        ),
        GoRoute(
          path: Routes.setupInterests,
          builder: (_, __) => const ChildInterestsPage(),
        ),
        GoRoute(
          path: Routes.setupLearning,
          builder: (_, __) => const ChildLearningStylePage(),
        ),
        GoRoute(
          path: Routes.setupSkills,
          builder: (_, __) => const ChildSkillsPage(),
        ),
        GoRoute(
          path: Routes.moreChildren,
          builder: (_, __) => const MoreChildrenPage(),
        ),
        GoRoute(
          path: Routes.dailyGoal,
          builder: (_, __) => const DailyGoalPage(),
        ),
        GoRoute(
          path: Routes.notifications,
          builder: (_, __) => const NotificationsPermissionPage(),
        ),
        GoRoute(
          path: Routes.home,
          builder: (_, __) => const Scaffold(body: Text('BERANDA')),
        ),
      ],
    );

Future<FakeData> _pumpApp(WidgetTester tester, FakeAuthRepository auth) async {
  SharedPreferences.setMockInitialValues({});
  tester.view
    ..physicalSize = const Size(390, 844) * 2
    ..devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final data = FakeData(withChildren: false);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        accountRepositoryProvider
            .overrideWithValue(FakeAccountRepository(data)),
        childRepositoryProvider.overrideWithValue(FakeChildRepository(data)),
      ],
      child: MaterialApp.router(
        theme: MiroTheme.light,
        routerConfig: _router(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: MiroLocaleScope(lang: 'id', child: child!),
        ),
      ),
    ),
  );
  return data;
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final f = find.text(text);
  await tester.ensureVisible(f.first);
  await tester.pumpAndSettle();
  await tester.tap(f.first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('alur 1: orang tua baru sampai Beranda', (tester) async {
    final auth = FakeAuthRepository(destination: AuthDestination.language);
    final data = await _pumpApp(tester, auth);
    await tester.pump(const Duration(seconds: 2)); // splash 1,8 s
    await tester.pumpAndSettle();

    // 23 Bahasa
    expect(find.text('Bahasa Indonesia'), findsOneWidget);
    await _tapText(tester, 'Bahasa Indonesia');
    await _tapText(tester, 'LANJUT');

    // 01 Tipe akun: LANJUT nonaktif sampai memilih
    expect(find.text('Orang Tua'), findsOneWidget);
    await _tapText(tester, 'Orang Tua');
    await _tapText(tester, 'LANJUT');

    // 15 Daftar: kirim kosong = error inline, lalu isi benar
    await _tapText(tester, 'BUAT AKUN');
    expect(find.text('Isi nama panggilanmu dulu, ya.'), findsOneWidget);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Dinda');
    await tester.enterText(fields.at(1), 'dinda@contoh.id');
    await tester.enterText(fields.at(2), 'rahasia123');
    await _tapText(tester, 'BUAT AKUN');
    expect(auth.calls, contains('signUp:parent'));

    // 16 Setup anak
    await tester.enterText(find.byType(TextField).first, 'Rafi');
    await tester.pumpAndSettle();
    await _tapText(tester, '6');
    await _tapText(tester, 'LANJUT');

    // 24 Kesukaan: maksimal 3
    await _tapText(tester, 'Menggambar');
    await _tapText(tester, 'Membaca');
    await _tapText(tester, 'Musik');
    await _tapText(tester, 'Olahraga'); // ditolak, bergoyang
    expect(find.text('3 dari 3 dipilih'), findsOneWidget);
    await _tapText(tester, 'LANJUT');

    // 25 Gaya belajar, 26 Keahlian
    await _tapText(tester, 'Visual');
    await _tapText(tester, 'LANJUT');
    await _tapText(tester, 'Motorik');
    await _tapText(tester, 'LANJUT');

    // 27: anak tersimpan sekali
    expect(find.text('Rafi siap berpetualang!'), findsOneWidget);
    expect(data.children.single.name, 'Rafi');
    expect(data.children.single.interests, ['gambar', 'baca', 'musik']);
    await _tapText(tester, 'NANTI SAJA');

    // 17 Target harian: pilih Serius 30
    await _tapText(tester, 'Serius');
    await _tapText(tester, 'LANJUT');
    expect(data.account.dailyGoalMinutes, 30);

    // 28 Izin notifikasi → Beranda
    await _tapText(tester, 'IZINKAN');
    expect(find.text('BERANDA'), findsOneWidget);
  });

  testWidgets('akun lama langsung ke Beranda tanpa onboarding ulang (H11)', (
    tester,
  ) async {
    await _pumpApp(
      tester,
      FakeAuthRepository(destination: AuthDestination.home),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('BERANDA'), findsOneWidget);
  });

  testWidgets('gagal masuk menampilkan pesan ramah, isi form tetap',
      (tester) async {
    final auth = FakeAuthRepository(
      destination: AuthDestination.welcome,
      failure: AuthFailure.invalidCredentials,
    );
    await _pumpApp(tester, auth);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await _tapText(tester, 'Orang Tua');
    await _tapText(tester, 'LANJUT');
    await _tapText(tester, 'Masuk');
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'dinda@contoh.id');
    await tester.enterText(fields.at(1), 'salah');
    await _tapText(tester, 'MASUK');
    expect(
      find.text('Email atau kata sandi belum cocok. Coba lagi, ya.'),
      findsOneWidget,
    );
    expect(find.text('dinda@contoh.id'), findsOneWidget);
  });
}
