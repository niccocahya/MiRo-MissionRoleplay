import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/widgets/kid_avatar.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_chip.dart';
import '../../shared/widgets/miro_controls.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_text_field.dart';
import '../../shared/widgets/miro_text_link.dart';
import '../adventure/labels.dart';
import 'mission_run_controller.dart';
import 'widgets/feeling_scale.dart';

/// Refleksi (HANDOFF 8). "SIMPAN" dan "Lewati" sama-sama menyimpan sesi
/// (DECISIONS C2), lalu ke Level naik / Lencana baru / Beranda.
class ReflectPage extends ConsumerStatefulWidget {
  const ReflectPage({super.key});

  @override
  ConsumerState<ReflectPage> createState() => _ReflectPageState();
}

class _ReflectPageState extends ConsumerState<ReflectPage> {
  final _note = TextEditingController();
  int? _parent;
  final _kids = <String, int>{};
  bool _same = true;
  bool _saving = false;
  bool _failed = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save({required bool skip}) async {
    if (_saving) return; // QA §5: aksi ganda
    final ctl = ref.read(missionRunProvider.notifier);
    ctl.setReflection(
      skip
          ? const RunReflection()
          : RunReflection(
              parentFeeling: _parent,
              childFeelings: Map.of(_kids),
              note: _note.text,
            ),
    );
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      final r = await ctl.commit();
      if (!mounted) return;
      if (ref.read(missionRunProvider)?.queuedOffline ?? false) {
        showMiroToast(context, context.tr('offline.queued'));
      }
      if (r.participants.any((p) => p.leveledUp)) {
        context.pushReplacement(Routes.levelUp);
      } else if (r.badges.isNotEmpty) {
        context.pushReplacement(Routes.newBadge);
      } else {
        context.go(Routes.adventure);
        await ctl.discard();
      }
    } on AppException {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final run = ref.watch(missionRunProvider);
    if (run == null) return const SizedBox.shrink();
    final lang = MiroLocaleScope.langOf(context);
    final account = ref.watch(accountProvider).value;
    final kids = ref.watch(childrenProvider).value ?? const <ChildProfile>[];
    final players = [
      for (final k in kids)
        if (run.childIds.contains(k.id)) k,
    ];
    final honorific = account?.isTeacher ?? false
        ? context.tr('role.short.teacher')
        : account?.honorific;
    final parentLabel = honorific == null || honorific.isEmpty
        ? context.tr('reflect.parentPlain')
        : context.tr('reflect.parent', args: {'who': honorific});

    void setKid(String id, int v) => setState(() {
          if (_same) {
            for (final k in players) {
              _kids[k.id] = v;
            }
          } else {
            _kids[id] = v;
          }
        });

    return MiroScaffold(
      header: Padding(
        padding: const EdgeInsets.fromLTRB(MiroSpace.x5, 10, 8, 0),
        child: Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: MiroPill(
                  label: run.mission.title(lang),
                  role: roleColor(run.mission.roleId),
                ),
              ),
            ),
            MiroTextLink(
              label: context.tr('common.skip'),
              tone: MiroTextLinkTone.ink,
              onPressed: _saving ? null : () => _save(skip: true),
            ),
          ],
        ),
      ),
      footer: MiroStickyFooter(
        above: _failed
            ? MiroBanner(
                tone: MiroBannerTone.danger,
                message: context.tr('reflect.saveError'),
              )
            : null,
        primary: MiroButton(
          label:
              _failed ? context.tr('common.retry') : context.tr('common.save'),
          loading: _saving,
          onPressed: () => _save(skip: false),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(context.tr('reflect.title'), style: MiroText.h1),
              ),
              MiroPill(
                label: context.tr('reflect.xp'),
                tone: MiroPillTone.amber,
              ),
            ],
          ),
          const SizedBox(height: MiroSpace.x5),
          _Label(
            text: parentLabel,
            value: _parent == null ? null : context.tr('feeling.$_parent'),
          ),
          const SizedBox(height: MiroSpace.x2),
          FeelingScale(
            value: _parent,
            label: parentLabel,
            onChanged: (v) => setState(() => _parent = v),
          ),
          if (!run.isClass) ...[
            const SizedBox(height: MiroSpace.x5),
            Row(
              children: [
                Expanded(child: _Label(text: context.tr('reflect.child'))),
                if (!run.isClass && players.length > 1)
                  MiroSwitch(
                    value: _same,
                    label: context.tr('reflect.same'),
                    onChanged: (v) => setState(() => _same = v),
                  ),
              ],
            ),
            const SizedBox(height: MiroSpace.x2),
          ],
          if (!run.isClass)
            for (final k in players)
              Padding(
                padding: const EdgeInsets.only(bottom: MiroSpace.x2),
                child: Row(
                  children: [
                    KidAvatar(child: k, size: 36),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        k.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MiroText.title,
                      ),
                    ),
                    FeelingScale(
                      size: 30,
                      expand: false,
                      value: _kids[k.id],
                      label: k.name,
                      onChanged: (v) => setKid(k.id, v),
                    ),
                  ],
                ),
              ),
          const SizedBox(height: MiroSpace.x4),
          MiroTextField(
            label: '${context.tr('reflect.note')} '
                '${context.tr('reflect.optional')}',
            hint: context.tr('reflect.noteHint'),
            controller: _note,
            maxLength: 280,
            maxLines: 3,
          ),
          const SizedBox(height: MiroSpace.x3),
          MiroBanner(
            icon: PhosphorIcons.info(PhosphorIconsStyle.bold),
            message: context.tr(
              'reflect.info',
              args: {
                'names': run.isClass
                    ? (ref.watch(activeClassProvider).value?.name ?? '')
                    : context.joinNames([for (final k in players) k.name]),
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label({required this.text, this.value});

  final String text;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(text, style: MiroText.title)),
        if (value != null)
          Text(
            value!,
            style: MiroText.label.copyWith(
              color: MiroColors.coral700,
              fontWeight: FontWeight.w900,
            ),
          ),
      ],
    );
  }
}
