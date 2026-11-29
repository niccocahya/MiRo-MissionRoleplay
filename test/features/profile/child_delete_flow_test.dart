import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:miro_app/core/l10n/tr.dart';
import 'package:miro_app/core/router/app_router.dart';
import 'package:miro_app/core/router/routes.dart';
import 'package:miro_app/core/theme/miro_theme.dart';
import 'package:miro_app/data/repositories/account_actions.dart';
import 'package:miro_app/data/repositories/auth_repository.dart';
import 'package:miro_app/data/repositories/fake_repositories.dart';
import 'package:miro_app/features/setup/setup_draft.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'phase6_golden_test.dart' show phase6Overrides;

/// Alur 5 (CODE_QUALITY §4): 36 Kelola anak → 39 Ubah data anak → 40 Hapus.
void main() {
  testWidgets('alur 5: hapus anak dengan mengetik namanya', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view
      ..physicalSize = const Size(390, 844) * 2
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final actions = FakeAccountActions();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...phase6Overrides(FakeData(), actions: actions),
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
    router.go(Routes.profile);
    await tester.pumpAndSettle();
    router.push(Routes.children);
    await tester.pumpAndSettle();
    expect(find.text('3 dari 5 anak'), findsOneWidget);

    // Ikon pensil di kartu Rafi (kartu pertama).
    await tester.tap(
      find.byIcon(PhosphorIcons.pencilSimple(PhosphorIconsStyle.bold)).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Ubah data Rafi'), findsWidgets);

    final del = find.text('Hapus profil Rafi');
    await tester.ensureVisible(del);
    await tester.pumpAndSettle();
    await tester.tap(del);
    await tester.pumpAndSettle();
    expect(find.text('Hapus profil Rafi?'), findsOneWidget);

    // Tombol HAPUS nonaktif sampai nama diketik dengan benar.
    await tester.tap(find.text('HAPUS').last);
    await tester.pumpAndSettle();
    expect(actions.calls, isEmpty);
    await tester.enterText(find.byType(TextField).last, 'rafi');
    await tester.pumpAndSettle();
    await tester.tap(find.text('HAPUS').last);
    await tester.pumpAndSettle();

    expect(actions.calls, ['deleteChild:child-rafi']);
    expect(find.text('Anak-anak'), findsOneWidget); // kembali ke Profil
  });
}
