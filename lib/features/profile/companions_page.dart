import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/models/models.dart';
import '../../data/repositories/companion_repository.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/mascot/mascot.dart';
import '../../shared/widgets/miro_avatar.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_card.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_sheet.dart';
import '../../shared/widgets/miro_text_link.dart';

final companionsProvider = FutureProvider<CompanionState>(
  (ref) => ref.watch(companionRepositoryProvider).members(),
);

/// Batas orang dewasa per akun (pemilik + pendamping): Gratis 2, Keluarga 3.
int memberLimit(Plan? plan) => plan == Plan.family ? 3 : 2;

/// Undang pendamping (HANDOFF 41): kode 6 karakter 48 jam, salin/kirim,
/// daftar pendamping. Pemilik akun tidak bisa dihapus.
class CompanionsPage extends ConsumerStatefulWidget {
  const CompanionsPage({super.key});

  @override
  ConsumerState<CompanionsPage> createState() => _CompanionsPageState();
}

class _CompanionsPageState extends ConsumerState<CompanionsPage> {
  String? _code;
  bool _busy = false;

  Future<void> _make() async {
    setState(() => _busy = true);
    try {
      final code = await ref.read(companionRepositoryProvider).createInvite();
      if (mounted) setState(() => _code = code);
    } on AppException catch (e) {
      if (mounted) {
        showMiroToast(
          context,
          context.tr(
            e.code == AppErrorCode.quota ? 'companions.limit' : 'common.failed',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(Companion c, String name) async {
    final ok = await showMiroSheet<bool>(
      context,
      child: MiroAlertSheet(
        title: context.tr('companions.removeTitle', args: {'name': name}),
        body: context.tr('companions.removeBody'),
        safeLabel: context.tr('common.cancel'),
        dangerLabel: context.tr('companions.remove'),
        safeVariant: MiroButtonVariant.secondary,
        onSafe: () => Navigator.of(context).pop(false),
        onDanger: () => Navigator.of(context).pop(true),
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(companionRepositoryProvider).remove(c.userId);
      ref.invalidate(companionsProvider);
    } on AppException {
      if (mounted) showMiroToast(context, context.tr('common.failed'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(companionsProvider);
    final account = ref.watch(accountProvider).value;
    final max = memberLimit(account?.plan);
    final ready = state.value?.serverReady ?? true;
    final members = state.value?.members ?? const <Companion>[];
    final code = _code;

    return MiroScaffold(
      header: MiroPageHeader(
        title: context.tr('companions.title'),
        onBack: () => context.pop(),
      ),
      footer: !ready
          ? null
          : MiroStickyFooter(
              primary: code == null
                  ? MiroButton(
                      label: context.tr('companions.make'),
                      loading: _busy,
                      onPressed: members.length >= max ? null : _make,
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: MiroButton(
                            label: context.tr('companions.copy'),
                            variant: MiroButtonVariant.secondary,
                            onPressed: () async {
                              await Clipboard.setData(
                                ClipboardData(text: code),
                              );
                              if (context.mounted) {
                                showMiroToast(
                                  context,
                                  context.tr('companions.copied'),
                                );
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: MiroSpace.x3),
                        Expanded(
                          child: MiroButton(
                            label: context.tr('companions.send'),
                            onPressed: () => SharePlus.instance.share(
                              ShareParams(
                                text: context.tr(
                                  'companions.shareText',
                                  args: {'code': code},
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScreenHero(
            title: context.tr('companions.headline'),
            body: context.tr('companions.body'),
            illustration: const MascotImage(
              pose: MascotPose.wave,
              height: 110,
              width: 84,
            ),
          ),
          const SizedBox(height: MiroSpace.x5),
          if (!ready)
            MiroBanner(
              tone: MiroBannerTone.cream,
              icon: PhosphorIcons.hourglass(PhosphorIconsStyle.bold),
              message: context.tr('companions.serverWait'),
            )
          else ...[
            if (code != null) ...[
              MiroCard(
                variant: MiroCardVariant.navy,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('companions.code'),
                      style: MiroText.label.copyWith(color: MiroColors.sky200),
                    ),
                    const SizedBox(height: MiroSpace.x3),
                    CodeBoxes(code: code),
                    const SizedBox(height: MiroSpace.x3),
                    Text(
                      context.tr('companions.valid'),
                      style: MiroText.label.copyWith(color: MiroColors.sky300),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: MiroSpace.x5),
            ],
            Text(
              context.tr(
                'companions.list',
                args: {'n': members.length, 'max': max},
              ),
              style: MiroText.h3,
            ),
            const SizedBox(height: MiroSpace.x3),
            if (state.hasError)
              MiroErrorView(onRetry: () => ref.invalidate(companionsProvider))
            else
              for (final c in members) ...[
                _MemberRow(
                  member: c,
                  onRemove: c.isOwner ? null : _remove,
                ),
                const SizedBox(height: 10),
              ],
          ],
        ],
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.member, required this.onRemove});

  final Companion member;
  final Future<void> Function(Companion, String)? onRemove;

  @override
  Widget build(BuildContext context) {
    final name =
        member.name.isEmpty ? context.tr('companions.unnamed') : member.name;
    return MiroCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      child: Row(
        children: [
          MiroAvatar(
            size: 44,
            initial: name.characters.first.toUpperCase(),
            background:
                member.isOwner ? MiroColors.coral100 : MiroColors.sky100,
          ),
          const SizedBox(width: MiroSpace.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: MiroText.title),
                Text(
                  member.isOwner
                      ? context.tr('companions.owner')
                      : context.tr('companions.member'),
                  style: MiroText.label.copyWith(color: MiroColors.ink2),
                ),
              ],
            ),
          ),
          if (onRemove != null)
            MiroTextLink(
              label: context.tr('companions.remove'),
              tone: MiroTextLinkTone.danger,
              onPressed: () => onRemove!(member, name),
            ),
        ],
      ),
    );
  }
}
