import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/settings_provider.dart';
import '../theme/miro_tokens.dart';

/// Transisi halaman (ANIMATION §2): maju = halaman baru geser masuk dari
/// kanan selebar layar, halaman lama ikut bergeser 30% ke kiri (paralaks),
/// kembali = kebalikannya. Hanya transform; "Kurangi animasi" = fade `fast`.
const Duration kPageTransitionDuration = MiroMotion.page;

bool _reduced(BuildContext context) {
  try {
    final chosen = ProviderScope.containerOf(context, listen: false)
        .read(settingsProvider)
        .reduceMotion;
    return chosen ?? MiroMotion.reduced(context);
  } catch (_) {
    return MiroMotion.reduced(context);
  }
}

Widget _slideBuilder(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  if (_reduced(context)) {
    return FadeTransition(opacity: animation, child: child);
  }
  final incoming = CurvedAnimation(
    parent: animation,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  final outgoing = CurvedAnimation(
    parent: secondaryAnimation,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  return SlideTransition(
    position: Tween(begin: const Offset(1, 0), end: Offset.zero)
        .animate(incoming),
    child: SlideTransition(
      position: Tween(begin: Offset.zero, end: const Offset(-0.3, 0))
          .animate(outgoing),
      child: child,
    ),
  );
}

/// Dipakai sebagai `pageBuilder` untuk `GoRoute`.
CustomTransitionPage<T> appPage<T>({
  required LocalKey key,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: key,
    child: child,
    transitionDuration: kPageTransitionDuration,
    reverseTransitionDuration: kPageTransitionDuration,
    transitionsBuilder: _slideBuilder,
  );
}

/// `pageBuilder` khusus 4 tab navigasi bawah: crossfade `fast`
/// (ANIMATION §2). Tab sejajar, jadi tidak terasa seperti membuka halaman.
CustomTransitionPage<T> appTabPage<T>({
  required LocalKey key,
  required Widget child,
  required int tabIndex,
}) {
  return CustomTransitionPage<T>(
    key: key,
    child: child,
    transitionDuration: MiroMotion.fast,
    reverseTransitionDuration: MiroMotion.fast,
    transitionsBuilder: (context, animation, secondaryAnimation, child) =>
        FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
      child: child,
    ),
  );
}

/// Pengganti `MaterialPageRoute` untuk `Navigator.push` manual.
PageRoute<T> appPageRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionDuration: kPageTransitionDuration,
    reverseTransitionDuration: kPageTransitionDuration,
    transitionsBuilder: _slideBuilder,
  );
}
