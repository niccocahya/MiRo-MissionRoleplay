import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/l10n/tr.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/repositories/class_repository.dart';
import '../widgets/dashed.dart';
import '../widgets/miro_pressable.dart';
import '../widgets/miro_sheet.dart';
import '../widgets/radio_card.dart';

/// Lingkaran bintang berwarna kelas (12, 52).
/// Warna kelas (desain 29): solid, dari warna peran + amber.
final kClassColors = [
  MiroRole.doctor.base,
  MiroRole.chef.base,
  MiroRole.artist.base,
  MiroRole.teacher.base,
  MiroRole.athlete.base,
  MiroColors.amber500,
];

class ClassBadge extends StatelessWidget {
  const ClassBadge({super.key, required this.colorIndex, this.size = 44});

  final int colorIndex;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: kClassColors[colorIndex % kClassColors.length],
        shape: BoxShape.circle,
      ),
      child: Icon(
        PhosphorIcons.star(PhosphorIconsStyle.fill),
        color: MiroColors.white,
        size: size * 0.45,
      ),
    );
  }
}

/// Pilih dan kelola kelas (HANDOFF 52). Tanpa kode kelas (DECISIONS C3).
/// Mengembalikan id kelas terpilih, atau `null`.
Future<String?> showClassSwitcherSheet(
  BuildContext context, {
  required List<Classroom> classes,
  required String? current,
  required String Function(String range) ageLabel,
  required VoidCallback onAdd,
}) =>
    showMiroSheet<String>(
      context,
      child: MiroSheet(
        title: context.tr('classes.title'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final c in classes) ...[
              RadioCard(
                title: c.name,
                subtitle: context.tr(
                  'classes.meta',
                  args: {
                    'n': c.estStudents,
                    'ages': ageLabel(c.ageRange),
                    'level': c.level.level,
                  },
                ),
                leading: ClassBadge(colorIndex: c.colorIndex),
                selected: c.id == current,
                onTap: () => Navigator.of(context).pop(c.id),
              ),
              const SizedBox(height: 10),
            ],
            MiroPressable(
              onTap: () {
                Navigator.of(context).pop();
                onAdd();
              },
              color: MiroColors.surface,
              lipColor: MiroColors.surface,
              lip: 0,
              radius: MiroRadius.xl,
              semanticsLabel: context.tr('classes.add'),
              excludeChildSemantics: true,
              child: DashedBorder(
                color: MiroColors.navy300,
                radius: MiroRadius.xl,
                child: SizedBox(
                  height: 56,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        PhosphorIcons.plus(PhosphorIconsStyle.bold),
                        size: 20,
                        color: MiroColors.navy700,
                      ),
                      const SizedBox(width: MiroSpace.x2),
                      Text(
                        context.tr('classes.add'),
                        style: MiroText.bodyStrong
                            .copyWith(fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
