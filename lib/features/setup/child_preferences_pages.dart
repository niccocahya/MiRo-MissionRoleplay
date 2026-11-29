import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/router/app_page_transition.dart';
import '../../core/constants/skills.dart';
import '../../core/l10n/tr.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../shared/widgets/choice_card.dart';
import '../../shared/widgets/mascot/mascot.dart';
import 'multi_pick_page.dart';
import 'setup_draft.dart';

/// Kegiatan kesukaan (24): maksimal 3. Kunci sama dengan mockup; nilai
/// yang disimpan ke `questionnaires.interests` (B15).
class ChildInterestsPage extends ConsumerWidget {
  const ChildInterestsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(setupDraftProvider);
    final items = <PickItem>[
      PickItem(
        id: 'gambar',
        label: context.tr('interest.gambar'),
        icon: PhosphorIconsBold.palette,
        color: MiroRole.artist.lip,
        soft: MiroRole.artist.soft,
      ),
      PickItem(
        id: 'baca',
        label: context.tr('interest.baca'),
        icon: PhosphorIconsBold.bookOpen,
        color: MiroRole.doctor.lip,
        soft: MiroRole.doctor.soft,
      ),
      PickItem(
        id: 'bicara',
        label: context.tr('interest.bicara'),
        icon: PhosphorIconsBold.microphone,
        color: MiroRole.teacher.lip,
        soft: MiroRole.teacher.soft,
      ),
      PickItem(
        id: 'musik',
        label: context.tr('interest.musik'),
        icon: PhosphorIconsBold.musicNotes,
        color: MiroColors.coral700,
        soft: MiroColors.coral100,
      ),
      PickItem(
        id: 'olahraga',
        label: context.tr('interest.olahraga'),
        icon: PhosphorIconsBold.soccerBall,
        color: MiroRole.athlete.lip,
        soft: MiroRole.athlete.soft,
      ),
      // Ikon panci untuk Memasak (HANDOFF 26: bukan ikon hati).
      PickItem(
        id: 'masak',
        label: context.tr('interest.masak'),
        icon: PhosphorIconsBold.cookingPot,
        color: MiroRole.chef.lip,
        soft: MiroRole.chef.soft,
      ),
    ];
    return MultiPickPage(
      step: 4.25,
      question:
          context.tr('interests.question', args: {'name': draft.name.trim()}),
      hint: context.tr('interests.hint'),
      counter:
          context.tr('interests.count', args: {'n': draft.interests.length}),
      items: items,
      selected: draft.interests,
      onToggle: ref.read(setupDraftProvider.notifier).toggleInterest,
      onBack: () => context.goBack(Routes.setupChild),
      onNext: () => context.go(Routes.setupLearning),
    );
  }
}

/// Gaya belajar (25, DECISIONS C5): Visual, Auditori, Kinestetik; boleh
/// lebih dari satu; kartu "Belum yakin? Tidak apa-apa".
class ChildLearningStylePage extends ConsumerWidget {
  const ChildLearningStylePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(setupDraftProvider);
    final items = <PickItem>[
      PickItem(
        id: 'visual',
        label: context.tr('learning.visual'),
        subtitle: context.tr('learning.visualDesc'),
        icon: PhosphorIconsBold.eye,
        color: MiroColors.sky700,
        soft: MiroColors.sky50,
      ),
      PickItem(
        id: 'auditory',
        label: context.tr('learning.auditory'),
        subtitle: context.tr('learning.auditoryDesc'),
        icon: PhosphorIconsBold.ear,
        color: MiroRole.teacher.lip,
        soft: MiroRole.teacher.soft,
      ),
      PickItem(
        id: 'kinesthetic',
        label: context.tr('learning.kinesthetic'),
        subtitle: context.tr('learning.kinestheticDesc'),
        icon: PhosphorIconsBold.personSimpleRun,
        color: MiroRole.athlete.lip,
        soft: MiroRole.athlete.soft,
      ),
    ];
    return MultiPickPage(
      step: 4.5,
      layout: ChoiceCardLayout.list,
      question:
          context.tr('learning.question', args: {'name': draft.name.trim()}),
      hint: context.tr('learning.hint'),
      counter: context
          .tr('learning.count', args: {'n': draft.learningStyles.length}),
      items: items,
      selected: draft.learningStyles,
      onToggle: ref.read(setupDraftProvider.notifier).toggleLearning,
      onBack: () => context.goBack(Routes.setupInterests),
      onNext: () => context.go(Routes.setupSkills),
      note: const _UnsureNote(),
    );
  }
}

class _UnsureNote extends StatelessWidget {
  const _UnsureNote();

  @override
  Widget build(BuildContext context) {
    return MascotTip(
      title: context.tr('learning.unsureTitle'),
      body: context.tr('learning.unsureBody'),
    );
  }
}

/// Keahlian yang ingin dilatih (26): 5 skill (DECISIONS F2), maksimal 3.
/// Disimpan sebagai kunci skill ke `parent_goals` (B15).
class ChildSkillsPage extends ConsumerWidget {
  const ChildSkillsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(setupDraftProvider);
    final colors = <String, (Color, Color)>{
      'motoric': (MiroColors.sky700, MiroColors.sky50),
      'creativity': (MiroRole.artist.lip, MiroRole.artist.soft),
      'empathy': (MiroRole.teacher.lip, MiroRole.teacher.soft),
      'literacy': (MiroRole.doctor.lip, MiroRole.doctor.soft),
      'cognitive': (MiroColors.navy700, MiroColors.navy100),
    };
    final items = [
      for (final key in const [
        'motoric',
        'creativity',
        'empathy',
        'literacy',
        'cognitive',
      ])
        PickItem(
          id: key,
          label: context.tr('skill.$key'),
          icon: skillIcon(key),
          color: colors[key]!.$1,
          soft: colors[key]!.$2,
        ),
    ];
    return MultiPickPage(
      step: 4.75,
      question:
          context.tr('skills.question', args: {'name': draft.name.trim()}),
      hint: context.tr('skills.hint'),
      counter:
          context.tr('interests.count', args: {'n': draft.focusSkills.length}),
      items: items,
      selected: draft.focusSkills,
      onToggle: ref.read(setupDraftProvider.notifier).toggleSkill,
      onBack: () => context.goBack(Routes.setupLearning),
      onNext: () => context.go(Routes.moreChildren),
    );
  }
}
