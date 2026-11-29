import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/router/app_page_transition.dart';
import '../../core/l10n/tr.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/repositories/auth_repository.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/mascot/mascot.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_text_field.dart';
import '../../shared/widgets/miro_text_link.dart';
import '../setup/setup_draft.dart';
import 'auth_form.dart';

/// Lupa kata sandi (43, HANDOFF 13e). Email terisi dari layar Masuk. Pesan
/// sukses sama untuk email terdaftar atau tidak (SECURITY §2); kirim ulang
/// setelah 60 detik.
class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key, this.initialEmail = ''});

  final String initialEmail;

  static const resendSeconds = 60;

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  late final _email = TextEditingController(text: widget.initialEmail);
  String? _error;
  bool _busy = false;
  bool _sent = false;
  int _wait = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _wait = ForgotPasswordPage.resendSeconds);
    _timer = Timer.periodic(MiroMotion.countdownTick, (t) {
      if (!mounted) return t.cancel();
      setState(() => _wait--);
      if (_wait <= 0) t.cancel();
    });
  }

  Future<void> _send() async {
    if (!kEmailPattern.hasMatch(_email.text.trim())) {
      setState(() => _error = context.tr('auth.errEmail'));
      return;
    }
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      await ref.read(authRepositoryProvider).sendPasswordReset(_email.text);
      if (!mounted) return;
      setState(() => _sent = true);
      _startCountdown();
    } on AuthFailureException {
      if (mounted) setState(() => _error = context.tr('auth.errNetwork'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final time = '0:${_wait.toString().padLeft(2, '0')}';
    return MiroScaffold(
      header: MiroPageHeader(onBack: () => context.goBack(Routes.auth)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: MiroSpace.x1),
          ScreenHero(
            title: context.tr('forgot.title'),
            body: context.tr('forgot.body'),
            illustration: const MascotImage(
              pose: MascotPose.main,
              height: 110,
              width: 78,
              float: true,
            ),
          ),
          const SizedBox(height: MiroSpace.x5),
          MiroTextField(
            label: context.tr('forgot.email'),
            icon: PhosphorIconsBold.envelopeSimple,
            controller: _email,
            error: _error,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            onSubmitted: (_) => _send(),
          ),
          if (_sent) ...[
            const SizedBox(height: MiroSpace.x4),
            MiroBanner(
              tone: MiroBannerTone.success,
              title: context.tr('forgot.sentTitle'),
              message: context.tr(
                'forgot.sentBody',
                args: {'email': _email.text.trim(), 'time': time},
              ),
            ),
          ],
          const SizedBox(height: MiroSpace.x4),
        ],
      ),
      footer: MiroStickyFooter(
        primary: MiroButton(
          label: context.tr(_sent ? 'forgot.resend' : 'forgot.cta'),
          loading: _busy,
          onPressed: _sent && _wait > 0 ? null : _send,
        ),
        secondary: MiroTextLink(
          label: context.tr('forgot.back'),
          tone: MiroTextLinkTone.ink,
          onPressed: () => context.go(Routes.auth),
        ),
      ),
    );
  }
}
