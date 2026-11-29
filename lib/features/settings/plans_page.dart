import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/app_info.dart';
import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/miro_tokens.dart';
import '../../core/utils/miro_date.dart';
import '../../data/billing/billing.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/kid_avatar.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/mascot/mascot.dart';
import '../../shared/widgets/miro_avatar.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_card.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_text_link.dart';
import '../adventure/labels.dart';
import 'billing_controller.dart';
import 'widgets/plan_widgets.dart';

/// Peran yang terbuka di paket Gratis (HANDOFF 46).
const kFreeRoles = {'chef', 'doctor'};

/// Paket Keluarga (HANDOFF 38). Status dari `parents.plan`, yang hanya diubah
/// server setelah pembelian diverifikasi (Fase 8, migrasi 0015).
class PlansPage extends ConsumerStatefulWidget {
  const PlansPage({super.key});

  @override
  ConsumerState<PlansPage> createState() => _PlansPageState();
}

class _PlansPageState extends ConsumerState<PlansPage> {
  bool _yearly = true;

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(accountProvider).value;
    final billing = ref.watch(billingProvider);
    ref.listen(billingProvider, (prev, next) {
      final issue = next.issue;
      if (issue != null && issue != prev?.issue) {
        showMiroToast(context, context.tr('plans.${issue.name}'));
        ref.read(billingProvider.notifier).clearIssue();
      }
      if (next.activated && prev?.activated != true) {
        showMiroToast(context, context.tr('plans.activated'));
      }
    });
    String price(String id, String fallbackKey) =>
        billing.prices[id] ?? context.tr(fallbackKey);
    final yearlyPrice = price(kFamilyYearly, 'plans.yearlyPrice');
    final monthlyPrice = price(kFamilyMonthly, 'plans.monthlyPrice');
    final kids = ref.watch(childrenProvider).value ?? const <ChildProfile>[];
    final family = account?.plan == Plan.family;
    final today = MiroDate.dayOf(ref.watch(clockProvider)());
    String day(int plus) {
      final d = DateTime.utc(today.year, today.month, today.day + plus);
      return '${d.day} ${context.monthName(d.month)}';
    }

    final first = kids.isEmpty ? '' : kids.first.name;
    final others = kids.skip(1).map((k) => k.name).toList();

    return MiroScaffold(
      header: MiroPageHeader(
        title: context.tr('plans.title'),
        onBack: () => context.pop(),
      ),
      footer: family
          ? null
          : MiroStickyFooter(
              above: Text(
                context.tr(
                  'plans.terms',
                  args: {
                    'date': day(7),
                    'price': _yearly ? yearlyPrice : monthlyPrice,
                    'period':
                        context.tr(_yearly ? 'plans.year' : 'plans.month'),
                  },
                ),
                textAlign: TextAlign.center,
                style: MiroText.small.copyWith(color: MiroColors.ink2),
              ),
              primary: MiroButton(
                label: context.tr('plans.cta'),
                loading: billing.busy,
                onPressed: () =>
                    ref.read(billingProvider.notifier).buy(yearly: _yearly),
              ),
              secondary: MiroTextLink(
                label: context.tr('plans.restore'),
                onPressed: billing.busy
                    ? null
                    : () => ref.read(billingProvider.notifier).restore(),
              ),
            ),
      body: family
          ? MiroEmptyState(
              illustration:
                  const MascotImage(pose: MascotPose.wave, height: 130),
              title: context.tr('plans.active'),
              body: _activeBody(context, account),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MiroCard(
                  variant: MiroCardVariant.tinted,
                  role: MiroRole.chef,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('plans.rolesTitle', args: {'name': first}),
                        style: MiroText.h3,
                      ),
                      const SizedBox(height: MiroSpace.x3),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (final r in MiroRole.values)
                            PlanRoleTile(
                              role: r,
                              open: !kFreeRoles.contains(r.name),
                            ),
                        ],
                      ),
                      const SizedBox(height: MiroSpace.x3),
                      Text(
                        context.tr('plans.rolesBody'),
                        style: MiroText.label.copyWith(color: MiroColors.ink2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: MiroSpace.x4),
                PlanBenefit(
                  leading: AvatarStack(
                    size: 30,
                    avatars: [
                      for (final k in kids.take(3))
                        KidAvatar(child: k, size: 30, border: true),
                    ],
                  ),
                  text: others.isEmpty
                      ? context.tr('plans.kidsPlain')
                      : context.tr(
                          'plans.kids',
                          args: {'names': context.joinNames(others)},
                        ),
                ),
                PlanBenefit(
                  leading: Icon(
                    PhosphorIcons.images(PhosphorIconsStyle.fill),
                    color: MiroColors.coral600,
                  ),
                  text: context.tr('plans.collage'),
                ),
                const SizedBox(height: MiroSpace.x4),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: PlanPriceCard(
                          title: context.tr('plans.yearly'),
                          price: yearlyPrice,
                          per: context.tr('plans.yearlyMonthly'),
                          note: context.tr('plans.save'),
                          highlight: true,
                          selected: _yearly,
                          onTap: () => setState(() => _yearly = true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: PlanPriceCard(
                          title: context.tr('plans.monthly'),
                          price: monthlyPrice,
                          per: context.tr('plans.perMonth'),
                          note: context.tr('plans.cancelAnytime'),
                          selected: !_yearly,
                          onTap: () => setState(() => _yearly = false),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: MiroSpace.x5),
                PlanTimeline(
                  steps: [
                    (context.tr('plans.today'), context.tr('plans.todayBody')),
                    (
                      day(5),
                      context
                          .tr('plans.reminder', args: {'mascot': kMascotName}),
                    ),
                    (day(7), context.tr('plans.firstPay')),
                  ],
                ),
              ],
            ),
    );
  }

  /// Akun dari toko: tanggal uji coba atau perpanjangan + tempat mengatur.
  String _activeBody(
    BuildContext context,
    Account? account,
  ) {
    if (account?.planSource != 'store') return context.tr('plans.activeBody');
    final trial = account?.trialEndsAt;
    final end = trial ?? account?.planExpiresAt;
    if (end == null) return context.tr('plans.activeBody');
    final local = end.toLocal();
    return context.tr(
      trial != null ? 'plans.trialBody' : 'plans.storeBody',
      args: {
        'date': '${local.day} ${context.monthName(local.month)}',
        'store': Platform.isIOS ? 'App Store' : 'Google Play',
      },
    );
  }
}
