import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/l10n/tr.dart';
import '../../core/services/face_blur_service.dart';
import '../../core/theme/miro_tokens.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_card.dart';
import '../../shared/widgets/miro_controls.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_list.dart';
import '../../shared/widgets/miro_sheet.dart';
import 'mission_run_controller.dart';

/// "Buramkan wajah otomatis" (HANDOFF 51), aktif secara bawaan.
class ClassBlurNotifier extends Notifier<bool> {
  @override
  bool build() => true;
  void set(bool v) => state = v;
}

final classBlurProvider =
    NotifierProvider<ClassBlurNotifier, bool>(ClassBlurNotifier.new);

/// Tambah foto kelas: buram wajah di perangkat sebelum masuk draf. Jika
/// deteksi gagal, tawarkan buram seluruh foto (cadangan manual).
Future<void> addClassPhoto(
  BuildContext context,
  WidgetRef ref,
  Uint8List bytes,
) async {
  final ctl = ref.read(missionRunProvider.notifier);
  if (!ref.read(classBlurProvider)) {
    ctl.addPhoto(bytes);
    return;
  }
  final blur = ref.read(faceBlurServiceProvider);
  final r = await blur.blurFaces(bytes);
  if (!context.mounted) return;
  if (r.failed) {
    final all = await showMiroSheet<bool>(
      context,
      child: MiroAlertSheet(
        title: context.tr('capture.blurFailed'),
        safeLabel: context.tr('capture.blurAll'),
        dangerLabel: context.tr('capture.keepPhoto'),
        safeVariant: MiroButtonVariant.primary,
        onSafe: () => Navigator.of(context).pop(true),
        onDanger: () => Navigator.of(context).pop(false),
      ),
    );
    if (all == true) {
      ctl.addPhoto(await blur.blurAll(bytes), blurred: true);
    } else if (all == false) {
      ctl.addPhoto(bytes);
    }
    return;
  }
  ctl.addPhoto(r.bytes, blurred: r.faces > 0);
}

/// Ketuk foto kelas: buram seluruh foto (manual) atau hapus.
Future<void> classPhotoActions(
  BuildContext context,
  WidgetRef ref,
  int index,
) async {
  final action = await showMiroSheet<String>(
    context,
    child: MiroSheet(
      title: context.tr('capture.photoActions'),
      child: MiroListGroup(
        children: [
          MiroListRow(
            icon: PhosphorIcons.drop(PhosphorIconsStyle.bold),
            title: context.tr('capture.blurAll'),
            onTap: () => Navigator.of(context).pop('blur'),
          ),
          MiroListRow(
            icon: PhosphorIcons.trash(PhosphorIconsStyle.bold),
            tone: MiroListTone.red,
            danger: true,
            title: context.tr('capture.remove'),
            onTap: () => Navigator.of(context).pop('remove'),
          ),
        ],
      ),
    ),
  );
  final ctl = ref.read(missionRunProvider.notifier);
  final run = ref.read(missionRunProvider);
  if (run == null || index >= run.photos.length) return;
  if (action == 'remove') ctl.removePhoto(index);
  if (action == 'blur') {
    ctl.replacePhoto(
      index,
      await ref.read(faceBlurServiceProvider).blurAll(run.photos[index]),
    );
  }
}

/// Toggle buram wajah + peringatan izin foto sekolah (HANDOFF 51).
class ClassCaptureExtras extends ConsumerWidget {
  const ClassCaptureExtras({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(classBlurProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MiroCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('capture.blurToggle'),
                      style: MiroText.title,
                    ),
                    Text(
                      context.tr('capture.blurBody'),
                      style: MiroText.label.copyWith(color: MiroColors.ink2),
                    ),
                  ],
                ),
              ),
              MiroSwitch(
                value: on,
                label: context.tr('capture.blurToggle'),
                onChanged: (v) => ref.read(classBlurProvider.notifier).set(v),
              ),
            ],
          ),
        ),
        const SizedBox(height: MiroSpace.x3),
        MiroBanner(
          tone: MiroBannerTone.cream,
          icon: PhosphorIcons.shieldWarning(PhosphorIconsStyle.bold),
          message: context.tr('capture.classWarning'),
        ),
      ],
    );
  }
}
