import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_page_transition.dart';
import '../../core/l10n/tr.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/mascot/mascot_says.dart';
import '../../shared/widgets/miro_avatar.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_pressable.dart';
import '../../shared/widgets/miro_text_field.dart';
import 'setup_draft.dart';

/// Setup anak (16, HANDOFF 13b): avatar, nama panggilan, usia. Usia memakai
/// grid tombol 48 (DECISIONS C9), 2 sampai 10 tahun. LANJUT nonaktif sampai
/// nama dan usia terisi.
class ChildBasicPage extends ConsumerStatefulWidget {
  const ChildBasicPage({super.key});

  @override
  ConsumerState<ChildBasicPage> createState() => _ChildBasicPageState();
}

class _ChildBasicPageState extends ConsumerState<ChildBasicPage> {
  late final _name = TextEditingController(
    text: ref.read(setupDraftProvider).name,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(setupDraftProvider);
    final notifier = ref.read(setupDraftProvider.notifier);
    final adding = draft.childrenAdded > 0;

    return OnboardingShell(
      step: OnboardingSteps.child,
      steps: OnboardingSteps.total,
      onBack: () =>
          context.goBack(adding ? Routes.moreChildren : Routes.accountType),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: MiroSpace.x2),
          MascotSays(text: context.tr('child.question')),
          const SizedBox(height: MiroSpace.x4),
          Text(
            context.tr('child.avatar'),
            style: MiroText.label.copyWith(color: MiroColors.ink),
          ),
          const SizedBox(height: MiroSpace.x2),
          Wrap(
            spacing: MiroSpace.x2,
            runSpacing: MiroSpace.x2,
            children: [
              for (var i = 0; i < kAvatarColors.length; i++)
                Semantics(
                  button: true,
                  selected: draft.colorIndex == i,
                  label: context.tr('child.avatarN', args: {'n': i + 1}),
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: () => notifier.setColor(i),
                    child: SizedBox.square(
                      dimension: 50,
                      child: Center(
                        child: MiroAvatar(
                          size: draft.colorIndex == i ? 38 : 44,
                          background: kAvatarColors[i],
                          ring: draft.colorIndex == i
                              ? MiroColors.coral500
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: MiroSpace.x4),
          MiroTextField(
            label: context.tr('child.name'),
            hint: context.tr('child.namePlaceholder'),
            helper: context.tr('child.nameHelper'),
            controller: _name,
            maxLength: 20,
            onChanged: notifier.setName,
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: MiroSpace.x4),
          Text(
            context.tr('child.age'),
            style: MiroText.label.copyWith(color: MiroColors.ink),
          ),
          const SizedBox(height: MiroSpace.x2),
          _AgeGrid(value: draft.age, onPick: notifier.setAge),
          const SizedBox(height: MiroSpace.x4),
        ],
      ),
      footer: MiroStickyFooter(
        primary: MiroButton(
          label: context.tr('common.next'),
          onPressed: draft.childBasicsValid
              ? () => context.go(Routes.setupInterests)
              : null,
        ),
      ),
    );
  }
}

/// Grid usia 2 sampai 10: 5 kolom selebar konten, sel ke-10 berisi
/// "tahun" (mockup 16, DECISIONS C9).
class _AgeGrid extends StatelessWidget {
  const _AgeGrid({required this.value, required this.onPick});

  final int? value;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    const gap = MiroSpace.x3;
    return LayoutBuilder(
      builder: (context, c) {
        final w = (c.maxWidth - gap * 4) / 5;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var age = 2; age <= 10; age++)
              SizedBox(
                width: w,
                child: MiroPressable(
                  onTap: () => onPick(age),
                  selected: value == age,
                  semanticsLabel: context.tr('child.ageN', args: {'n': age}),
                  excludeChildSemantics: true,
                  color: value == age ? MiroColors.navy900 : MiroColors.surface,
                  lipColor: value == age ? MiroColors.navy950 : MiroColors.line,
                  lip: MiroLip.card,
                  radius: MiroRadius.lg,
                  border: value == age
                      ? null
                      : Border.all(color: MiroColors.line, width: 2),
                  child: ConstrainedBox(
                    constraints:
                        const BoxConstraints(minHeight: MiroSize.touch),
                    child: Center(
                      child: Text(
                        '$age',
                        style: MiroText.title.copyWith(
                          color:
                              value == age ? MiroColors.white : MiroColors.ink,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            SizedBox(
              width: w,
              height: MiroSize.touch,
              child: Center(
                child: Text(context.tr('child.years'), style: MiroText.label),
              ),
            ),
          ],
        );
      },
    );
  }
}
