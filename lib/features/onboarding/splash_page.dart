import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/tr.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/repositories/auth_repository.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/mascot/mascot.dart';
import '../../shared/widgets/motion/miro_motion.dart';
import '../setup/setup_draft.dart';

/// Splash (14, HANDOFF 13b): logo, nama, tagline, Mink melambai, indikator
/// memuat. Lanjut otomatis setelah minimal 1,8 detik (bukan "ketuk di mana
/// saja") ke layar yang ditentukan sesi (ARCHITECTURE §3.1). Akun lama
/// langsung ke Beranda tanpa onboarding ulang (DECISIONS H11).
class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key, this.autoNavigate = true});

  /// `false` di golden test (tanpa router).
  final bool autoNavigate;

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> {
  @override
  void initState() {
    super.initState();
    if (widget.autoNavigate) unawaited(_route());
  }

  Future<void> _route() async {
    final results = await Future.wait<Object?>([
      Future.delayed(MiroMotion.splash),
      ref
          .read(authRepositoryProvider)
          .restore()
          .catchError((Object _) => AuthDestination.welcome),
    ]);
    if (!mounted) return;
    context.go(Routes.forDestination(results[1]! as AuthDestination));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const MoodBackground(),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: screenGutter(context)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: MiroSpace.x10),
                  MiroPopIn(
                    alignment: Alignment.topLeft,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(MiroRadius.xl),
                        boxShadow: [
                          BoxShadow(
                            color: MiroColors.navy950.withValues(alpha: 0.35),
                            offset: const Offset(0, MiroLip.button),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.asset(
                        'assets/brand/miro-logo-512.png',
                        cacheWidth: 216,
                        semanticLabel: 'MiRO',
                      ),
                    ),
                  ),
                  const SizedBox(height: MiroSpace.x4),
                  MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.5,
                    child: Text(
                      'MiRO',
                      style: MiroText.display.copyWith(
                        fontSize: 56,
                        height: 60 / 56,
                      ),
                    ),
                  ),
                  const SizedBox(height: MiroSpace.x1),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 260),
                    child: Text(
                      context.tr('splash.tagline'),
                      style: MiroText.h3.copyWith(
                        fontWeight: FontWeight.w800,
                        color: MiroColors.navy700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: MiroSpace.x8),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              context.tr('splash.loading'),
                              style: MiroText.label.copyWith(
                                color: MiroColors.navy700,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const MascotImage(
                        pose: MascotPose.wave,
                        height: 306,
                        width: 250,
                        float: true,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
