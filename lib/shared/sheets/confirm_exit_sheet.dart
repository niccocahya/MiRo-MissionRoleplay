import 'package:flutter/material.dart';

import '../../core/l10n/tr.dart';
import '../../core/theme/miro_tokens.dart';
import '../widgets/mascot/mascot.dart';
import '../widgets/miro_progress.dart';
import '../widgets/miro_sheet.dart';

/// Konfirmasi keluar misi (HANDOFF 33): Mink bingung, progres langkah,
/// "LANJUT MAIN" (fokus awal, lebih lebar) dan "BERHENTI". Mengembalikan
/// `true` jika berhenti. Tombol kembali Android = lanjut main.
Future<bool> showConfirmExitSheet(
  BuildContext context, {
  required String names,
  required int step,
  required int total,
}) async {
  final stop = await showMiroSheet<bool>(
    context,
    child: MiroAlertSheet(
      title: context.tr('exit.title'),
      body: context.tr(
        'exit.body',
        args: {'names': names, 'n': step, 'total': total},
      ),
      illustration: Stack(
        alignment: Alignment.center,
        children: [
          const MascotImage(pose: MascotPose.sad, height: 120),
          Positioned(
            right: 0,
            top: 0,
            child: ExcludeSemantics(
              child: Text(
                '?',
                style: MiroText.display.copyWith(color: MiroColors.sky500),
              ),
            ),
          ),
        ],
      ),
      extra: total == 0
          ? null
          : Row(
              children: [
                Expanded(
                  child: MiroProgressBar(
                    value: step / total,
                    color: MiroColors.green500,
                  ),
                ),
                const SizedBox(width: MiroSpace.x3),
                Text(
                  context
                      .tr('exit.progress', args: {'n': step, 'total': total}),
                  style: MiroText.label.copyWith(fontWeight: FontWeight.w900),
                ),
              ],
            ),
      safeLabel: context.tr('exit.continue'),
      dangerLabel: context.tr('exit.stop'),
      onSafe: () => Navigator.of(context).pop(false),
      onDanger: () => Navigator.of(context).pop(true),
    ),
  );
  return stop ?? false;
}
