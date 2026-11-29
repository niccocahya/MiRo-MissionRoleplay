import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_sheet.dart';
import '../../shared/widgets/miro_text_field.dart';
import '../onboarding/auth_form.dart';

/// Ganti email (fitur lama): Supabase mengirim konfirmasi ke email baru.
Future<void> showChangeEmailSheet(BuildContext context, WidgetRef ref) =>
    showMiroSheet<void>(
      context,
      child: _OneFieldSheet(
        title: context.tr('editProfile.changeEmail'),
        label: context.tr('editProfile.newEmail'),
        keyboard: TextInputType.emailAddress,
        validate: (v) => kEmailPattern.hasMatch(v.trim())
            ? null
            : context.tr('editProfile.emailError'),
        submit: (v) => ref.read(accountActionsProvider).changeEmail(v.trim()),
        doneMessage: context.tr('editProfile.emailSent'),
      ),
    );

/// Ganti kata sandi (fitur lama, minimal 6 karakter seperti sebelumnya).
Future<void> showChangePasswordSheet(BuildContext context, WidgetRef ref) =>
    showMiroSheet<void>(
      context,
      child: _OneFieldSheet(
        title: context.tr('editProfile.changePassword'),
        label: context.tr('editProfile.newPassword'),
        hint: context.tr('editProfile.passwordHint'),
        obscure: true,
        validate: (v) =>
            v.length >= 6 ? null : context.tr('editProfile.passwordShort'),
        submit: (v) => ref.read(accountActionsProvider).changePassword(v),
        doneMessage: context.tr('editProfile.passwordSaved'),
      ),
    );

class _OneFieldSheet extends StatefulWidget {
  const _OneFieldSheet({
    required this.title,
    required this.label,
    required this.validate,
    required this.submit,
    required this.doneMessage,
    this.hint,
    this.obscure = false,
    this.keyboard,
  });

  final String title;
  final String label;
  final String? hint;
  final bool obscure;
  final TextInputType? keyboard;
  final String? Function(String) validate;
  final Future<void> Function(String) submit;
  final String doneMessage;

  @override
  State<_OneFieldSheet> createState() => _OneFieldSheetState();
}

class _OneFieldSheetState extends State<_OneFieldSheet> {
  final _c = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    final err = widget.validate(_c.text);
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.submit(_c.text);
      if (!mounted) return;
      Navigator.of(context).pop();
      showMiroToast(context, widget.doneMessage);
    } on AppException {
      if (mounted) setState(() => _error = context.tr('common.failed'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MiroSheet(
      title: widget.title,
      showClose: true,
      footer: MiroButton(
        label: context.tr('common.save'),
        loading: _busy,
        onPressed: _go,
      ),
      child: MiroTextField(
        label: widget.label,
        hint: widget.hint,
        controller: _c,
        obscure: widget.obscure,
        keyboardType: widget.keyboard,
        error: _error,
      ),
    );
  }
}
