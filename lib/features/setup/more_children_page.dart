import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/router/app_page_transition.dart';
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

    // Desain 27: warna chip per jenis (kesukaan, gaya belajar, keahlian).
    final chips = <(String, MiroPillTone)>[
      for (final i in draft.interests)
        (context.tr('interest.$i'), MiroPillTone.coral),
      for (final l in draft.learningStyles)
        (context.tr('learning.$l'), MiroPillTone.sky),
      for (final s in draft.focusSkills)
        (context.tr('skill.$s'), MiroPillTone.green),
    ];
    void addAnother() {
      ref.read(setupDraftProvider.notifier).startAnotherChild();
      context.go(Routes.setupChild);
    }

    return OnboardingShell(
      step: 5,
      steps: 7,
      onBack: () => context.goBack(Routes.setupSkills),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: MiroSpace.x2),
          MiroCard(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
            child: Column(
              children: [
                MiroAvatar(
                  size: 72,
                  background: kAvatarColors[draft.colorIndex],
                ),
                const SizedBox(height: MiroSpace.x3),
                Text(
                  context.tr('more.title', args: {'name': name}),
                  textAlign: TextAlign.center,
                  style: MiroText.h2,
                ),
                const SizedBox(height: MiroSpace.x3),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      context.tr('child.ageN', args: {'n': draft.age ?? 0}),
                      style:
                          MiroText.label.copyWith(fontWeight: FontWeight.w900),
                    ),
                    for (final (label, tone) in chips)
                      MiroPill(label: label, tone: tone),
                  ],
                ),
                MiroTextLink(
                  label: context.tr('more.edit', args: {'name': name}),
                  onPressed: () => context.go(Routes.setupChild),
                ),
              ],
            ),
          ),
          const SizedBox(height: MiroSpace.x4),
          MascotSays(text: context.tr('more.question', args: {'name': name})),
          const SizedBox(height: MiroSpace.x3),
          if (_saving)
            MiroBanner(message: context.tr('more.saving'))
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
          if (_saving || _failed) const SizedBox(height: MiroSpace.x3),
          Text(context.tr('more.note'), style: MiroText.caption),
          const SizedBox(height: MiroSpace.x4),
        ],
      ),
      // Desain 27: tombol utama "Tambah anak", "Nanti saja" sebagai tautan.
      footer: canAdd
          ? MiroStickyFooter(
              primary: MiroButton(
                label: context.tr('more.add'),
                icon: PhosphorIcons.usersThree(PhosphorIconsStyle.bold),
                onPressed: saved ? addAnother : null,
              ),
              secondary: MiroTextLink(
                label: context.tr('common.later'),
                tone: MiroTextLinkTone.ink,
                onPressed: saved ? () => context.go(Routes.dailyGoal) : null,
              ),
            )
          : MiroStickyFooter(
              primary: MiroButton(
                label: context.tr('common.next'),
                onPressed: saved ? () => context.go(Routes.dailyGoal) : null,
              ),
            ),
    );
  }
}
