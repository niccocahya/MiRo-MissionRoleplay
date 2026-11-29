import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/l10n/tr.dart';
import '../../core/providers/recent_accounts_provider.dart';
import '../../core/theme/miro_tokens.dart';
import '../../shared/widgets/miro_avatar.dart';
import '../../shared/widgets/miro_list.dart';
import '../../shared/widgets/miro_text_field.dart';

/// Validasi email sederhana (UX §4): ada nama, @, domain dengan titik.
final kEmailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$');

/// Batas sandi minimal (PRD F1, SECURITY §2).
const kMinPasswordLength = 8;

/// Isi dan error form daftar/masuk (layar 15).
class AuthFormController {
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  String? nameError;
  String? emailError;
  String? passwordError;

  void clearErrors() => nameError = emailError = passwordError = null;

  /// Validasi saat kirim; isi form tidak pernah dihapus saat error (UX §4).
  bool validate({
    required bool register,
    required String Function(String key) tr,
  }) {
    clearErrors();
    if (register && name.text.trim().isEmpty) nameError = tr('auth.errName');
    if (!kEmailPattern.hasMatch(email.text.trim())) {
      emailError = tr('auth.errEmail');
    }
    if (register && password.text.trim().length < kMinPasswordLength) {
      passwordError = tr('auth.errPassword');
    } else if (!register && password.text.isEmpty) {
      passwordError = tr('auth.errPassword');
    }
    return nameError == null && emailError == null && passwordError == null;
  }

  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
  }
}

/// Field daftar/masuk (layar 15).
class AuthFields extends StatelessWidget {
  const AuthFields({
    super.key,
    required this.form,
    required this.register,
    required this.onSubmit,
  });

  final AuthFormController form;
  final bool register;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    String tr(String k) => context.tr(k);
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (register) ...[
            MiroTextField(
              label: tr('auth.name'),
              icon: PhosphorIconsBold.user,
              hint: tr('auth.namePlaceholder'),
              controller: form.name,
              error: form.nameError,
              maxLength: 20,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.nickname],
            ),
            const SizedBox(height: MiroSpace.x4),
          ],
          MiroTextField(
            label: tr('auth.email'),
            icon: PhosphorIconsBold.envelopeSimple,
            hint: tr('auth.emailPlaceholder'),
            controller: form.email,
            error: form.emailError,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
          ),
          const SizedBox(height: MiroSpace.x4),
          MiroTextField(
            label: tr('auth.password'),
            icon: PhosphorIconsBold.lockKey,
            controller: form.password,
            error: form.passwordError,
            helper: register ? tr('auth.passwordHelper') : null,
            obscure: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => onSubmit(),
            autofillHints: [
              register ? AutofillHints.newPassword : AutofillHints.password,
            ],
          ),
        ],
      ),
    );
  }
}

/// Daftar akun terakhir di atas form masuk (DECISIONS B14).
class RecentAccountsList extends StatelessWidget {
  const RecentAccountsList({
    super.key,
    required this.accounts,
    required this.onPick,
  });

  final List<RecentAccount> accounts;
  final ValueChanged<RecentAccount> onPick;

  @override
  Widget build(BuildContext context) {
    return MiroListGroup(
      title: context.tr('auth.recent'),
      children: [
        for (final a in accounts.take(3))
          MiroListRow(
            title: a.displayName,
            subtitle: a.email,
            onTap: () => onPick(a),
            trailing: MiroAvatar(
              size: 32,
              initial: a.displayName,
              background: MiroColors.coral100,
            ),
          ),
      ],
    );
  }
}
