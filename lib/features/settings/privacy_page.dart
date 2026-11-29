import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/providers/settings_provider.dart';
import '../../core/router/app_page_transition.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/sheets/type_confirm_sheet.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/miro_controls.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_list.dart';
import '../legal/legal_page.dart';

/// Privasi dan data anak (HANDOFF 42). Tanpa baris rekaman suara (C4) dan
/// tanpa laporan email (belum ada layanan pengirim; tidak menjanjikan fitur
/// yang tidak ada). Unduh data dan hapus akun memakai layanan lama.
class PrivacyPage extends ConsumerStatefulWidget {
  const PrivacyPage({super.key});

  @override
  ConsumerState<PrivacyPage> createState() => _PrivacyPageState();
}

class _PrivacyPageState extends ConsumerState<PrivacyPage> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on AppException {
      if (mounted) showMiroToast(context, context.tr('common.failed'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _legal(String title, bool privacy) {
    final id = MiroLocaleScope.langOf(context) == 'id';
    Navigator.of(context, rootNavigator: true).push(
      appPageRoute(
        LegalPage(
          title: title,
          sections: privacy
              ? (id ? kPrivacyPolicyId : kPrivacyPolicyEn)
              : (id ? kTermsOfServiceId : kTermsOfServiceEn),
        ),
      ),
    );
  }

  Future<void> _deleteAccount() async {
    final ok = await showTypeConfirmSheet(
      context,
      title: context.tr('privacy.deleteTitle'),
      body: context.tr('privacy.deleteBody'),
      word: context.tr('privacy.deleteWord'),
      confirmLabel: context.tr('privacy.deleteConfirm'),
    );
    if (!ok || !mounted) return;
    await _run(() async {
      await ref.read(accountActionsProvider).deleteAccount();
      if (mounted) context.go(Routes.splash);
    });
  }

  @override
  Widget build(BuildContext context) {
    final photos = ref.watch(settingsProvider.select((s) => s.photos));
    return MiroScaffold(
      header: MiroPageHeader(
        title: context.tr('privacy.title'),
        onBack: () => context.pop(),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MiroBanner(
            tone: MiroBannerTone.success,
            icon: PhosphorIcons.shieldCheck(PhosphorIconsStyle.bold),
            message: context.tr('privacy.promise'),
          ),
          const SizedBox(height: MiroSpace.x5),
          MiroListGroup(
            title: context.tr('privacy.permissions'),
            children: [
              MiroListRow(
                icon: PhosphorIcons.camera(PhosphorIconsStyle.bold),
                tone: MiroListTone.coral,
                title: context.tr('privacy.photos'),
                subtitle: context.tr('privacy.photosBody'),
                trailing: MiroSwitch(
                  value: photos,
                  label: context.tr('privacy.photos'),
                  onChanged: (v) =>
                      ref.read(settingsProvider.notifier).setPhotos(v),
                ),
              ),
            ],
          ),
          const SizedBox(height: MiroSpace.x5),
          MiroListGroup(
            title: context.tr('privacy.data'),
            children: [
              MiroListRow(
                icon: PhosphorIcons.downloadSimple(PhosphorIconsStyle.bold),
                title: context.tr('privacy.export'),
                subtitle: context.tr('privacy.exportBody'),
                onTap: _busy
                    ? null
                    : () => _run(ref.read(accountActionsProvider).exportData),
              ),
              MiroListRow(
                icon: PhosphorIcons.fileText(PhosphorIconsStyle.bold),
                tone: MiroListTone.navy,
                title: context.tr('privacy.policy'),
                subtitle: context.tr('privacy.policyBody'),
                onTap: () => _legal(context.tr('privacy.policy'), true),
              ),
              MiroListRow(
                icon: PhosphorIcons.scroll(PhosphorIconsStyle.bold),
                tone: MiroListTone.navy,
                title: context.tr('privacy.terms'),
                onTap: () => _legal(context.tr('privacy.terms'), false),
              ),
              MiroListRow(
                icon: PhosphorIcons.trash(PhosphorIconsStyle.bold),
                tone: MiroListTone.red,
                danger: true,
                title: context.tr('privacy.deleteAccount'),
                subtitle: context.tr('privacy.deleteAccountBody'),
                onTap: _busy ? null : _deleteAccount,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
