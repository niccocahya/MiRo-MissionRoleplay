import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/router/app_page_transition.dart';
import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/repositories/class_repository.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/mascot/mascot.dart';
import '../../shared/widgets/mascot/mascot_says.dart';
import '../../shared/sheets/class_switcher_sheet.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_card.dart';
import '../../shared/widgets/miro_chip.dart';
import '../../shared/widgets/miro_controls.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_pressable.dart';
import '../../shared/widgets/miro_text_field.dart';

/// Rentang usia kelas (migrasi 0007).
const kClassAgeRanges = ['3-4', '4-5', '5-6', '6-7', '7-8'];

/// "5 sampai 6 tahun".
String classAgeLabel(BuildContext context, String range) {
  final p = range.split('-');
  return context.tr('class.ageRange', args: {'a': p.first, 'b': p.last});
}

/// Setup kelas Guru (HANDOFF 29, DECISIONS C6): satu layar, nama, warna,
/// usia, perkiraan jumlah siswa. Tidak ada nama siswa di mana pun.
/// [fromOnboarding]: lanjut ke Target harian; selain itu kembali.
class ClassSetupPage extends ConsumerStatefulWidget {
  const ClassSetupPage({super.key, this.fromOnboarding = true});

  final bool fromOnboarding;

  @override
  ConsumerState<ClassSetupPage> createState() => _ClassSetupPageState();
}

class _ClassSetupPageState extends ConsumerState<ClassSetupPage> {
  final _name = TextEditingController();
  int _color = 3;
  String _ages = '5-6';
  int _students = 20;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _next() =>
      widget.fromOnboarding ? context.go(Routes.dailyGoal) : context.pop();

  Future<void> _save(bool ready) async {
    if (!ready) return _next();
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = context.tr('class.nameError'));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final id = await ref.read(classRepositoryProvider).create(
            NewClassroom(
              name: name,
              ageRange: _ages,
              estStudents: _students,
              colorIndex: _color,
            ),
          );
      ref.invalidate(classesProvider);
      await ref.read(activeClassIdProvider.notifier).select(id);
      if (mounted) _next();
    } on AppException {
      if (mounted) showMiroToast(context, context.tr('common.failed'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = ref.watch(classesProvider).value?.serverReady ?? true;
    final who = ref.watch(accountProvider).value?.honorific ?? 'Bu';
    final footer = MiroStickyFooter(
      primary: MiroButton(
        label: context.tr('common.next'),
        loading: _saving,
        onPressed: () => _save(ready),
      ),
    );
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MascotSays(
          pose: MascotPose.wave,
          text: context.tr('class.setupTitle', args: {'who': who}),
        ),
        const SizedBox(height: MiroSpace.x4),
        if (!ready) ...[
          MiroBanner(
            tone: MiroBannerTone.cream,
            icon: PhosphorIcons.hourglass(PhosphorIconsStyle.bold),
            message: context.tr('class.serverWait'),
          ),
          const SizedBox(height: MiroSpace.x4),
        ],
        MiroTextField(
          label: context.tr('class.name'),
          hint: context.tr('class.nameHint'),
          controller: _name,
          error: _error,
          maxLength: 30,
        ),
        const SizedBox(height: MiroSpace.x4),
        Text(context.tr('class.color'), style: MiroText.cardTitle),
        const SizedBox(height: MiroSpace.x2),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < kClassColors.length; i++)
              MiroPressable(
                onTap: () => setState(() => _color = i),
                radius: MiroRadius.md,
                color: kClassColors[i],
                lipColor: MiroColors.navy200,
                lip: MiroLip.iconButton,
                selected: i == _color,
                semanticsLabel: context.tr('class.colorN', args: {'n': i + 1}),
                border: Border.all(
                  color: i == _color ? MiroColors.navy900 : kClassColors[i],
                  width: 3,
                ),
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(
                    PhosphorIcons.star(PhosphorIconsStyle.fill),
                    color: MiroColors.white,
                    size: 20,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: MiroSpace.x4),
        Text(context.tr('class.age'), style: MiroText.cardTitle),
        const SizedBox(height: MiroSpace.x2),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final r in kClassAgeRanges)
              MiroChip(
                label: classAgeLabel(context, r),
                selected: _ages == r,
                onTap: () => setState(() => _ages = r),
              ),
          ],
        ),
        const SizedBox(height: MiroSpace.x4),
        // Desain 29: satu kartu, label di kiri dan stepper ringkas di kanan.
        MiroCard(
          lip: 0,
          padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('class.students'),
                      style: MiroText.cardTitle,
                    ),
                    Text(
                      context.tr('class.noNames'),
                      style: MiroText.small.copyWith(color: MiroColors.ink3),
                    ),
                  ],
                ),
              ),
              MiroStepper(
                compact: true,
                value: _students,
                min: 1,
                max: 60,
                onChanged: (v) => setState(() => _students = v),
              ),
            ],
          ),
        ),
      ],
    );
    // Dari onboarding: latar gradien + progres seperti layar setup lain (29).
    if (widget.fromOnboarding) {
      return OnboardingShell(
        step: OnboardingSteps.child,
        steps: OnboardingSteps.total,
        onBack: () => context.goBack(Routes.auth),
        body: body,
        footer: footer,
      );
    }
    return MiroScaffold(
      header: MiroPageHeader(onBack: () => context.pop()),
      footer: footer,
      body: body,
    );
  }
}
