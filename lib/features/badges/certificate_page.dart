import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/app_info.dart';
import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/services/image_export.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/dashed.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/mascot/mascot.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../adventure/labels.dart';
import 'badge_providers.dart';

/// Sertifikat peran (HANDOFF 32). Menggantikan `certificate_detail_page` dan
/// `all_certificates_page` lama. Unduh = PNG 1080×1350 ke galeri.
class CertificatePage extends ConsumerStatefulWidget {
  const CertificatePage({super.key, required this.child, required this.cert});

  final ChildProfile child;
  final CertificateInfo cert;

  @override
  ConsumerState<CertificatePage> createState() => _CertificatePageState();
}

class _CertificatePageState extends ConsumerState<CertificatePage> {
  final _paper = GlobalKey();
  bool _busy = false;

  Future<void> _export({required bool share}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final width = _paper.currentContext?.size?.width ?? 350;
    final role = context.roleFull(widget.cert.roleId);
    final text = context.tr(
      'cert.shareText',
      args: {'role': role, 'name': widget.child.name},
    );
    final png = await ImageExport.capture(_paper, pixelRatio: 1080 / width);
    final name = 'miro-sertifikat-${widget.cert.roleId}';
    final ok = png != null &&
        (share
            ? await ImageExport.share(png, name, text)
            : await ImageExport.saveToGallery(png, name));
    if (!mounted) return;
    setState(() => _busy = false);
    if (!share || !ok) {
      showMiroToast(
        context,
        context.tr(ok ? 'cert.saved' : 'collage.saveFailed'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(accountProvider).value;
    final who = [account?.honorific, account?.name]
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .join(' ');
    final companion = who.isEmpty ? context.tr('cert.companion') : who;
    final c = widget.cert;
    final role = context.roleFull(c.roleId);
    final lang = MiroLocaleScope.langOf(context);
    final peak =
        lang == 'id' ? c.peakTitleId : (c.peakTitleEn ?? c.peakTitleId);
    final body = c.legacy || peak == null
        ? context.tr('cert.bodyLegacy', args: {'role': role, 'who': companion})
        : context.tr(
            'cert.body',
            args: {
              'n': c.missions,
              'role': role,
              'peak': peak,
              'who': companion,
            },
          );

    return MiroScaffold(
      header: MiroPageHeader(
        title: context.tr('cert.title'),
        onBack: () => context.pop(),
      ),
      footer: MiroStickyFooter(
        primary: Row(
          children: [
            Expanded(
              child: MiroButton(
                label: context.tr('cert.share'),
                variant: MiroButtonVariant.secondary,
                icon: PhosphorIcons.shareNetwork(PhosphorIconsStyle.bold),
                onPressed: _busy ? null : () => _export(share: true),
              ),
            ),
            const SizedBox(width: MiroSpace.x3),
            Expanded(
              child: MiroButton(
                label: context.tr('cert.download'),
                icon: PhosphorIcons.downloadSimple(PhosphorIconsStyle.bold),
                loading: _busy,
                onPressed: () => _export(share: false),
              ),
            ),
          ],
        ),
      ),
      body: RepaintBoundary(
        key: _paper,
        child: AspectRatio(
          aspectRatio: 1080 / 1350,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: MiroColors.cream100,
              borderRadius: BorderRadius.circular(MiroRadius.xl),
              border: Border.all(color: MiroColors.amber500, width: 3),
            ),
            child: DashedBorder(
              color: MiroColors.amber300,
              radius: MiroRadius.lg,
              child: FittedBox(
                child: SizedBox(
                  width: 320,
                  height: 400,
                  child: Column(
                    children: [
                      const SizedBox(height: 18),
                      Image.asset('assets/brand/miro-logo-512.png', height: 40),
                      const SizedBox(height: 8),
                      Text(
                        context.tr('cert.heading'),
                        style: MiroText.label.copyWith(
                          color: MiroColors.amber800,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(context.tr('cert.to'), style: MiroText.caption),
                      Text(
                        widget.child.name,
                        style: MiroText.display.copyWith(fontSize: 40),
                      ),
                      Text(
                        context.tr('cert.name', args: {'role': role}),
                        style: MiroText.title.copyWith(
                          color: roleColor(c.roleId).lip,
                        ),
                      ),
                      Expanded(
                        child: MascotImage(
                          pose: MascotPose.winFor(roleColor(c.roleId)),
                          height: 130,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                        child: Text(
                          body,
                          textAlign: TextAlign.center,
                          style: MiroText.label.copyWith(color: MiroColors.ink),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                        child: Row(
                          children: [
                            Expanded(
                              child: _Foot(
                                label: context.tr('cert.date'),
                                value: c.earnedAt == null
                                    ? '-'
                                    : context.longDate(c.earnedAt!),
                              ),
                            ),
                            Expanded(
                              child: _Foot(
                                label: context.tr('cert.with'),
                                value: context.tr(
                                  'cert.withValue',
                                  args: {
                                    'mascot': kMascotName,
                                    'who': companion,
                                  },
                                ),
                                end: true,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Foot extends StatelessWidget {
  const _Foot({required this.label, required this.value, this.end = false});

  final String label;
  final String value;
  final bool end;

  @override
  Widget build(BuildContext context) {
    final align = end ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(label, style: MiroText.small.copyWith(color: MiroColors.ink2)),
        Text(
          value,
          textAlign: end ? TextAlign.end : TextAlign.start,
          style: MiroText.small.copyWith(
            color: MiroColors.ink,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}
