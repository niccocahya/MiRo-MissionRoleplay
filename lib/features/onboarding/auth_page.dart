import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/router/app_page_transition.dart';
import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/providers/language_provider.dart';
import '../../core/providers/recent_accounts_provider.dart';
import '../../core/router/routes.dart';
import '../../core/services/crash_reporting.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/models/models.dart';
import '../../data/repositories/auth_repository.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_controls.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_text_link.dart';
import '../setup/setup_draft.dart';
import 'auth_form.dart';

/// Daftar atau masuk (15, HANDOFF 13b). Validasi saat kirim dengan pesan di
/// bawah field (UX §4); tombol nonaktif dan memuat selama proses (QA §5).
/// Logika auth di `SupabaseAuthRepository` (pindahan dari layar lama).
class AuthPage extends ConsumerStatefulWidget {
  const AuthPage({super.key, this.loginFirst = false});

  final bool loginFirst;

  @override
  ConsumerState<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends ConsumerState<AuthPage> {
  late bool _register = !widget.loginFirst;
  final _form = AuthFormController();
  bool _busy = false;
  String? _banner;

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  String _failureText(AuthFailure f) => context.tr(
        switch (f) {
          AuthFailure.emailTaken => 'auth.errEmailTaken',
          AuthFailure.invalidCredentials => 'auth.errInvalidCredentials',
          AuthFailure.passwordTooShort => 'auth.errPassword',
          AuthFailure.invalidEmail => 'auth.errEmail',
          AuthFailure.profileSetupFailed => 'auth.errProfileSetup',
          AuthFailure.network => 'auth.errNetwork',
          AuthFailure.generic => 'auth.errGeneric',
        },
      );

  Future<void> _submit() async {
    setState(() => _banner = null);
    if (!_form.validate(register: _register, tr: context.tr)) {
      setState(() {});
      return;
    }
    setState(() => _busy = true);
    final auth = ref.read(authRepositoryProvider);
    final lang = ref.read(languageProvider);
    final type = ref.read(setupDraftProvider).accountType ?? AccountType.parent;
    try {
      final AuthDestination dest;
      if (_register) {
        dest = await auth.signUp(
          name: _form.name.text,
          email: _form.email.text,
          password: _form.password.text,
          languageCode: lang,
          type: type,
        );
        await ref.read(accountRepositoryProvider).setAccountType(type);
      } else {
        dest = await auth.signIn(
          email: _form.email.text,
          password: _form.password.text,
          languageCode: lang,
        );
      }
      await ref.read(recentAccountsProvider.notifier).remember(
            _form.email.text,
            _register ? _form.name.text : _form.email.text.split('@').first,
          );
      ref.invalidate(accountProvider);
      ref.invalidate(childrenProvider);
      if (mounted) context.go(Routes.forDestination(dest));
    } on AuthFailureException catch (e) {
      if (!mounted) return;
      setState(() {
        if (e.failure == AuthFailure.invalidEmail) {
          _form.emailError = _failureText(e.failure);
        } else if (e.failure == AuthFailure.passwordTooShort) {
          _form.passwordError = _failureText(e.failure);
        } else {
          _banner = _failureText(e.failure);
        }
      });
    } catch (e, st) {
      unawaited(CrashReporting.report(e, st));
      if (mounted) setState(() => _banner = context.tr('auth.errGeneric'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = ref.watch(setupDraftProvider.select((d) => d.accountType));
    final recent = ref.watch(recentAccountsProvider);
    final title = _register
        ? (type == AccountType.teacher
            ? 'auth.titleRegisterTeacher'
            : 'auth.titleRegisterParent')
        : 'auth.titleLogin';

    return OnboardingShell(
      plain: true,
      step: OnboardingSteps.auth,
      steps: OnboardingSteps.total,
      onBack: () => context.goBack(Routes.accountType),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: MiroSpace.x3),
          MiroSegmented<bool>(
            options: [
              (true, context.tr('auth.tabRegister')),
              (false, context.tr('auth.tabLogin')),
            ],
            value: _register,
            onChanged: (v) => setState(() {
              _register = v;
              _form.clearErrors();
              _banner = null;
            }),
          ),
          const SizedBox(height: MiroSpace.x4),
          Semantics(
            header: true,
            child: Text(
              context.tr(title),
              style: MiroText.h1.copyWith(fontSize: 28, height: 34 / 28),
            ),
          ),
          const SizedBox(height: MiroSpace.x1),
          Text(
            context.tr(_register ? 'auth.subRegister' : 'auth.subLogin'),
            style: MiroText.body,
          ),
          const SizedBox(height: MiroSpace.x4),
          if (!_register && recent.isNotEmpty) ...[
            RecentAccountsList(
              accounts: recent,
              onPick: (a) => setState(() => _form.email.text = a.email),
            ),
            const SizedBox(height: MiroSpace.x4),
          ],
          if (_banner != null) ...[
            MiroBanner(tone: MiroBannerTone.danger, message: _banner!),
            const SizedBox(height: MiroSpace.x4),
          ],
          AuthFields(form: _form, register: _register, onSubmit: _submit),
          if (!_register)
            Align(
              alignment: Alignment.centerRight,
              child: MiroTextLink(
                label: context.tr('auth.forgot'),
                onPressed: () => context.push(
                  '${Routes.forgot}?email=${Uri.encodeQueryComponent(_form.email.text)}',
                ),
              ),
            ),
          const SizedBox(height: MiroSpace.x4),
        ],
      ),
      footer: MiroStickyFooter(
        primary: MiroButton(
          label: context.tr(_register ? 'auth.ctaRegister' : 'auth.ctaLogin'),
          loading: _busy,
          icon:
              _register ? null : PhosphorIcons.signIn(PhosphorIconsStyle.bold),
          onPressed: _submit,
        ),
      ),
    );
  }
}
