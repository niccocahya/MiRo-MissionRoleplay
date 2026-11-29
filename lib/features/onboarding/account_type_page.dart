import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/router/app_page_transition.dart';
import '../../core/l10n/tr.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/choice_card.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/mascot/mascot.dart';
import '../../shared/widgets/mascot/mascot_says.dart';
import '../../shared/widgets/miro_avatar.dart';
import '../../shared/widgets/miro_button.dart';
import '../setup/setup_draft.dart';

/// Tipe akun (01, HANDOFF 1): Orang Tua atau Guru. Satu contoh konkret per
/// kartu, tanpa daftar fitur bercentang (DECISIONS B7). Ketuk kartu yang
/// sudah terpilih membatalkan pilihan.
class AccountTypePage extends ConsumerWidget {
  const AccountTypePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final picked = ref.watch(setupDraftProvider.select((d) => d.accountType));
    final draft = ref.read(setupDraftProvider.notifier);

    void pick(AccountType t) => draft.setAccountType(picked == t ? null : t);

    return OnboardingShell(
      step: OnboardingSteps.accountType,
      steps: OnboardingSteps.total,
      onBack: () => context.goBack(Routes.language),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: MiroSpace.x3),
          MascotSays(
            pose: MascotPose.wave,
            text: context.tr('account.question'),
            mascotHeight: 142,
            mascotWidth: 116,
            bubbleLift: 62,
          ),
          const SizedBox(height: MiroSpace.x5),
          ChoiceCard(
            large: true,
            title: context.tr('account.parentTitle'),
            subtitle: context.tr('account.parentDesc'),
            icon: PhosphorIconsFill.usersThree,
            selected: picked == AccountType.parent,
            onTap: () => pick(AccountType.parent),
            footer: _Example(
              text: context.tr('account.parentExample'),
              leading: AvatarStack(
                avatars: [
                  for (final c in kAvatarColors.take(3))
                    MiroAvatar(size: 28, background: c, border: true),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          ChoiceCard(
            large: true,
            title: context.tr('account.teacherTitle'),
            subtitle: context.tr('account.teacherDesc'),
            icon: PhosphorIconsFill.chalkboardTeacher,
            selected: picked == AccountType.teacher,
            onTap: () => pick(AccountType.teacher),
            footer: _Example(
              text: context.tr('account.teacherExample'),
              leading: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: MiroRole.teacher.base,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  PhosphorIcons.star(PhosphorIconsStyle.bold),
                  size: 16,
                  color: MiroColors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: MiroSpace.x3),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: MiroSpace.x1),
            child: Text(context.tr('account.note'), style: MiroText.caption),
          ),
          const SizedBox(height: MiroSpace.x3),
        ],
      ),
      footer: MiroStickyFooter(
        primary: MiroButton(
          label: context.tr('common.next'),
          onPressed: picked == null ? null : () => context.go(Routes.auth),
        ),
      ),
    );
  }
}

class _Example extends StatelessWidget {
  const _Example({required this.text, required this.leading});

  final String text;
  final Widget leading;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        leading,
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: MiroText.label.copyWith(color: MiroColors.ink),
          ),
        ),
      ],
    );
  }
}
