import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/router/routes.dart';
import '../../core/services/crash_reporting.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/models/models.dart';
import '../../data/repositories/supabase_repositories.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/mascot/mascot_says.dart';
import '../../shared/widgets/miro_avatar.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_card.dart';
import '../../shared/widgets/miro_chip.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_pressable.dart';
import '../../shared/widgets/miro_text_link.dart';
import 'setup_draft.dart';

/// Batas anak per paket (DECISIONS C1).
int childLimit(Plan plan) => plan == Plan.family ? 5 : 1;

/// "Ada si kecil lain?" (27). Menyimpan anak dari draft saat dibuka, sekali
/// saja (id disimpan di draft, sehingga coba lagi tidak membuat anak dobel,
/// QA §5). Lalu: tambah anak lain (kembali ke 16) atau lanjut ke target.
class MoreChildrenPage extends ConsumerStatefulWidget {
  const MoreChildrenPage({super.key});

  @override
  ConsumerState<MoreChildrenPage> createState() => _MoreChildrenPageState();
}

class _MoreChildrenPageState extends ConsumerState<MoreChildrenPage> {
  bool _saving = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_save());
  }

  Future<void> _save() async {
    final draft = ref.read(setupDraftProvider);
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      final id = await ref
          .read(childRepositoryProvider)
          .createChild(draft.toNewChild(), existingId: draft.savedChildId);
      ref.read(setupDraftProvider.notifier).markSaved(id);
      ref.invalidate(childrenProvider);
    } catch (e, st) {
      final partial = partialChildId(e);
      if (partial != null) {
        ref.read(setupDraftProvider.notifier).markSaved(partial);
      }
      unawaited(CrashReporting.report(e, st));
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(setupDraftProvider);
    final account = ref.watch(accountProvider).value;
    final kids = ref.watch(childrenProvider).value ?? const [];
    final canAdd = kids.length < childLimit(account?.plan ?? Plan.free);
    final name = draft.name.trim();
    final saved = !_saving && !_failed;

    final chips = [
      context.tr('child.ageN', args: {'n': draft.age ?? 0}),
      for (final i in draft.interests) context.tr('interest.$i'),
      for (final l in draft.learningStyles) context.tr('learning.$l'),
      for (final s in draft.focusSkills) context.tr('skill.$s'),
    ];

    return OnboardingShell(
      step: 5,
      steps: 7,
      onBack: () => context.go(Routes.setupSkills),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: MiroSpace.x2),
          MascotSays(text: context.tr('more.question', args: {'name': name})),
          const SizedBox(height: MiroSpace.x4),
          MiroCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    MiroAvatar(
                      size: 52,
                      background: kAvatarColors[draft.colorIndex],
                    ),
                    const SizedBox(width: MiroSpace.x3),
                    Expanded(
                      child: Text(
                        context.tr('more.title', args: {'name': name}),
                        style: MiroText.title,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: MiroSpace.x3),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final c in chips)
                      MiroPill(label: c, tone: MiroPillTone.sky),
                  ],
                ),
                MiroTextLink(
                  label: context.tr('more.edit', args: {'name': name}),
                  tone: MiroTextLinkTone.sky,
                  textAlign: TextAlign.start,
                  onPressed: () => context.go(Routes.setupChild),
                ),
              ],
            ),
          ),
          const SizedBox(height: MiroSpace.x3),
          if (_saving)
            MiroBanner(
              tone: MiroBannerTone.info,
              message: context.tr('more.saving'),
            )
          else if (_failed)
            MiroBanner(
              tone: MiroBannerTone.danger,
              message: context.tr('more.saveFailed'),
              action: MiroButton(
                label: context.tr('common.retry'),
                size: MiroButtonSize.s,
                expand: false,
                variant: MiroButtonVariant.secondary,
                onPressed: _save,
              ),
            ),
          if (saved && canAdd) ...[
            _DashedAdd(
              label: context.tr('more.add'),
              onTap: () {
                ref.read(setupDraftProvider.notifier).startAnotherChild();
                context.go(Routes.setupChild);
              },
            ),
            const SizedBox(height: MiroSpace.x2),
          ],
          Text(context.tr('more.note'), style: MiroText.caption),
          const SizedBox(height: MiroSpace.x4),
        ],
      ),
      footer: MiroStickyFooter(
        primary: MiroButton(
          label: context.tr('common.later'),
          variant: MiroButtonVariant.secondary,
          onPressed: saved ? () => context.go(Routes.dailyGoal) : null,
        ),
      ),
    );
  }
}

/// Tombol garis putus-putus "Tambah anak" (HANDOFF 19, 27, 36).
class _DashedAdd extends StatelessWidget {
  const _DashedAdd({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MiroPressable(
      onTap: onTap,
      color: MiroColors.surface,
      lipColor: MiroColors.app,
      lip: 0,
      radius: MiroRadius.lg,
      border: Border.all(color: MiroColors.navy300, width: 2),
      semanticsLabel: label,
      excludeChildSemantics: true,
      child: SizedBox(
        height: 52,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              PhosphorIcons.plus(PhosphorIconsStyle.bold),
              size: 20,
              color: MiroColors.ink2,
            ),
            const SizedBox(width: MiroSpace.x2),
            Text(
              label,
              style: MiroText.bodyStrong.copyWith(color: MiroColors.ink2),
            ),
          ],
        ),
      ),
    );
  }
}
