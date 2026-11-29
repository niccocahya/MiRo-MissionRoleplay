import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/app_info.dart';
import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/miro_avatar.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_chip.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_list.dart';
import '../../shared/widgets/miro_text_field.dart';
import 'account_sheets.dart';

/// Ubah profil orang tua (HANDOFF 44): nama panggilan + pratinjau sapaan
/// Mink, sapaan, email, ganti email/sandi (fitur lama).
class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {
  final _name = TextEditingController();
  String _honorific = 'Bunda';
  bool _loaded = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = context.tr('editProfile.nameError'));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(accountActionsProvider).updateName(name);
      await ref.read(accountRepositoryProvider).setHonorific(_honorific);
      ref.invalidate(accountProvider);
      if (!mounted) return;
      showMiroToast(context, context.tr('editProfile.saved'));
      context.pop();
    } on AppException {
      if (mounted) showMiroToast(context, context.tr('common.failed'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(accountProvider).value;
    if (!_loaded && account != null) {
      _loaded = true;
      _name.text = account.name;
      _honorific = account.honorific ?? 'Bunda';
    }
    final name = _name.text.trim();
    final who = [_honorific, name].where((s) => s.isNotEmpty).join(' ');

    return MiroScaffold(
      header: MiroPageHeader(
        title: context.tr('editProfile.title'),
        onBack: () => context.pop(),
      ),
      footer: MiroStickyFooter(
        primary: MiroButton(
          label: context.tr('common.save'),
          loading: _saving,
          onPressed: _save,
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: MiroAvatar(
              size: 88,
              initial: name.isEmpty ? '' : name.characters.first.toUpperCase(),
              background: MiroColors.coral100,
              ring: MiroColors.coral200,
            ),
          ),
          const SizedBox(height: MiroSpace.x5),
          MiroTextField(
            label: context.tr('editProfile.name'),
            controller: _name,
            error: _error,
            helper: who.isEmpty
                ? null
                : context.tr(
                    'editProfile.preview',
                    args: {'mascot': kMascotName, 'who': who},
                  ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: MiroSpace.x4),
          Text(
            context.tr('editProfile.honorific', args: {'mascot': kMascotName}),
            style: MiroText.label.copyWith(color: MiroColors.ink2),
          ),
          const SizedBox(height: MiroSpace.x2),
          // Desain 44: tiga tombol terpisah, terpilih navy.
          Row(
            children: [
              for (final (i, (v, key)) in const [
                ('Bunda', 'editProfile.bunda'),
                ('Ayah', 'editProfile.ayah'),
                ('', 'editProfile.other'),
              ].indexed) ...[
                if (i > 0) const SizedBox(width: MiroSpace.x2),
                Expanded(
                  child: MiroChip(
                    label: context.tr(key),
                    selected: _honorific == v,
                    onTap: () => setState(() => _honorific = v),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: MiroSpace.x5),
          MiroListGroup(
            children: [
              MiroListRow(
                icon: PhosphorIcons.envelopeSimple(PhosphorIconsStyle.bold),
                title: context.tr('editProfile.email'),
                subtitle: account?.email ?? '',
                value: context.tr('editProfile.changeEmail'),
                onTap: () => showChangeEmailSheet(context, ref),
              ),
              MiroListRow(
                icon: PhosphorIcons.lockKey(PhosphorIconsStyle.bold),
                tone: MiroListTone.navy,
                title: context.tr('editProfile.changePassword'),
                onTap: () => showChangePasswordSheet(context, ref),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
