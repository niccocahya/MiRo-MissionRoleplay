import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/router/app_page_transition.dart';
import '../../core/l10n/tr.dart';
import '../../core/utils/copy.dart';
import '../../core/providers/data_providers.dart';
import '../../core/router/routes.dart';
import '../../core/services/image_service.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/mascot/mascot.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_chip.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_list.dart';
import '../../shared/widgets/miro_sheet.dart';
import '../../shared/widgets/miro_text_link.dart';
import '../adventure/labels.dart';
import 'class_capture.dart';
import 'mission_run_controller.dart';
import 'offline_sync.dart';
import 'widgets/photo_slots.dart';

/// Abadikan momen (HANDOFF 7): maksimal 3 foto setelah langkah terakhir,
/// sebelum Perayaan. Foto dikompres dan bebas EXIF di perangkat.
class CapturePage extends ConsumerWidget {
  const CapturePage({super.key});

  static const _tilt = [-0.052, 0.035, -0.026]; // −3°, 2°, −1,5°

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final camera = await showMiroSheet<bool>(
      context,
      child: MiroSheet(
        title: context.tr('capture.pickTitle'),
        child: MiroListGroup(
          children: [
            MiroListRow(
              icon: PhosphorIcons.camera(PhosphorIconsStyle.bold),
              title: context.tr('capture.camera'),
              onTap: () => Navigator.of(context).pop(true),
            ),
            MiroListRow(
              icon: PhosphorIcons.image(PhosphorIconsStyle.bold),
              title: context.tr('capture.gallery'),
              onTap: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    );
    if (camera == null) return;
    final result = await ref.read(imageServiceProvider).pick(camera: camera);
    if (!context.mounted) return;
    switch (result) {
      case PhotoReady(:final bytes):
        if (ref.read(missionRunProvider)?.isClass ?? false) {
          await addClassPhoto(context, ref, bytes);
        } else {
          ref.read(missionRunProvider.notifier).addPhoto(bytes);
        }
      case PhotoFailed(:final error):
        showMiroToast(
          context,
          context.tr(
            error == PhotoError.tooBig ? 'capture.tooBig' : 'capture.failed',
          ),
        );
      case null:
        break;
    }
  }

  Future<void> _remove(BuildContext context, WidgetRef ref, int i) async {
    final ok = await showMiroSheet<bool>(
      context,
      child: MiroAlertSheet(
        title: context.tr('capture.removeTitle'),
        body: context.tr('capture.removeBody'),
        safeLabel: context.tr('capture.keep'),
        dangerLabel: context.tr('capture.remove'),
        safeVariant: MiroButtonVariant.secondary,
        onSafe: () => Navigator.of(context).pop(false),
        onDanger: () => Navigator.of(context).pop(true),
      ),
    );
    if (ok == true) ref.read(missionRunProvider.notifier).removePhoto(i);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final run = ref.watch(missionRunProvider);
    if (run == null) return const SizedBox.shrink();
    final kids = ref.watch(childrenProvider).value ?? const <ChildProfile>[];
    final teacher = run.isClass;
    final names = teacher
        ? (ref.watch(activeClassProvider).value?.name ?? '')
        : context.joinNames([
            for (final k in kids)
              if (run.childIds.contains(k.id)) k.name,
          ]);
    final photos = run.photos;
    void next() => context.pushReplacement(Routes.done(run.mission.id));

    return MiroScaffold(
      // Panel biru muda di belakang judul (desain 07: tinggi 246, sudut 32).
      backgroundDecoration: teacher ? null : const MiroHeaderPanel(height: 246),
      header: MiroPageHeader(
        onBack: () => context.goBack(Routes.play(run.mission.id)),
        trailing: MiroPill(
          label: context.trFor('capture.allDone', teacher: teacher),
          tone: MiroPillTone.sky,
        ),
      ),
      footer: MiroStickyFooter(
        primary: MiroButton(
          label: ref.watch(offlineSyncProvider).offline
              ? context.tr('offline.saveLater')
              : context.trFor('capture.save', teacher: teacher),
          onPressed: photos.isEmpty ? null : next,
        ),
        secondary: MiroTextLink(
          label: context.tr('capture.skip'),
          onPressed: () {
            for (var i = photos.length - 1; i >= 0; i--) {
              ref.read(missionRunProvider.notifier).removePhoto(i);
            }
            next();
          },
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScreenHero(
            title: context.trFor('capture.title', teacher: teacher),
            body: context.trFor(
              'capture.body',
              teacher: teacher,
              args: {'names': names},
            ),
            illustration: const MascotImage(
              pose: MascotPose.main,
              height: 118,
              width: 84,
              float: true,
            ),
          ),
          if (ref.watch(offlineSyncProvider).offline) ...[
            const SizedBox(height: MiroSpace.x3),
            Semantics(
              liveRegion: true,
              child: MiroBanner(
                tone: MiroBannerTone.info,
                icon: PhosphorIcons.wifiSlash(PhosphorIconsStyle.bold),
                message: context.tr('offline.banner'),
              ),
            ),
          ],
          const SizedBox(height: MiroSpace.x5),
          Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 150,
                    child: i < photos.length
                        ? PhotoPolaroid(
                            bytes: photos[i],
                            label: i < run.photoBlurred.length &&
                                    run.photoBlurred[i]
                                ? context.tr('capture.blurred')
                                : context.trFor(
                                    'capture.slot',
                                    teacher: teacher,
                                    args: {'n': i + 1},
                                  ),
                            tilt: _tilt[i],
                            semantics: context
                                .tr('capture.photoLabel', args: {'n': i + 1}),
                            onTap: () => teacher
                                ? classPhotoActions(context, ref, i)
                                : _remove(context, ref, i),
                          )
                        : EmptyPhotoSlot(
                            enabled: i == photos.length,
                            onTap: () => _add(context, ref),
                          ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: MiroSpace.x3),
          Text(
            context.tr('capture.count', args: {'n': photos.length}),
            style: MiroText.label.copyWith(color: MiroColors.ink2),
          ),
          const SizedBox(height: MiroSpace.x5),
          if (teacher)
            const ClassCaptureExtras()
          else ...[
            MascotTip(
              outlined: true,
              title: context.tr('capture.tipTitle'),
              body: context.tr('capture.tip'),
            ),
            const SizedBox(height: MiroSpace.x3),
            MiroBanner(
              tone: MiroBannerTone.cream,
              bordered: true,
              icon: PhosphorIcons.star(PhosphorIconsStyle.fill),
              message: context.tr('capture.bonus'),
            ),
          ],
        ],
      ),
    );
  }
}
