import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/tr.dart';
import '../../core/providers/language_provider.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../shared/widgets/choice_card.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/mascot/mascot.dart';
import '../../shared/widgets/mascot/mascot_says.dart';
import '../../shared/widgets/miro_button.dart';

/// Pilih bahasa (23, HANDOFF 13c): layar pertama setelah Splash. Dua kartu
/// dengan kode teks "ID"/"EN" di kotak 48 (bukan bendera). Bahasa langsung
/// diterapkan saat dipilih agar pengguna melihat hasilnya.
class LanguagePage extends ConsumerStatefulWidget {
  const LanguagePage({super.key});

  @override
  ConsumerState<LanguagePage> createState() => _LanguagePageState();
}

class _LanguagePageState extends ConsumerState<LanguagePage> {
  /// Bawaan = bahasa yang sedang aktif (desain 23: ID sudah terpilih).
  late String? _picked = ref.read(languageProvider);

  Future<void> _pick(String code) async {
    setState(() => _picked = code);
    await ref.read(languageProvider.notifier).setLanguage(code);
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingShell(
      step: OnboardingSteps.language,
      steps: OnboardingSteps.total,
      showBack: false,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: MiroSpace.x3),
          MascotSays(
            pose: MascotPose.wave,
            text: context.tr('lang.question'),
            mascotHeight: 142,
            mascotWidth: 116,
            bubbleLift: 62,
          ),
          const SizedBox(height: MiroSpace.x4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: MiroSpace.x1),
            child: Text(
              context.tr('lang.note'),
              style: MiroText.label.copyWith(color: MiroColors.ink2),
            ),
          ),
          const SizedBox(height: MiroSpace.x2),
          // Nama dan keterangan tiap bahasa ditulis dalam bahasanya sendiri.
          for (final (code, label, sub) in const [
            (
              'id',
              'Bahasa Indonesia',
              'Semua misi dan tips dalam Bahasa Indonesia'
            ),
            ('en', 'English', 'Missions and tips in English'),
          ]) ...[
            ChoiceCard(
              title: label,
              subtitle: sub,
              icon: null,
              leading:
                  _CodeBox(code: code.toUpperCase(), selected: _picked == code),
              selected: _picked == code,
              onTap: () => _pick(code),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
      footer: MiroStickyFooter(
        primary: MiroButton(
          label: context.tr('common.next'),
          onPressed:
              _picked == null ? null : () => context.go(Routes.accountType),
        ),
      ),
    );
  }
}

class _CodeBox extends StatelessWidget {
  const _CodeBox({required this.code, required this.selected});

  final String code;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? MiroColors.coral500 : MiroColors.coral100,
        borderRadius: BorderRadius.circular(MiroRadius.md),
      ),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Text(
          code,
          style: MiroText.title.copyWith(
            color: selected ? MiroColors.white : MiroColors.coral700,
          ),
        ),
      ),
    );
  }
}
