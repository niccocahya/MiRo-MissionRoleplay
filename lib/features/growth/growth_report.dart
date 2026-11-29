import 'package:flutter/widgets.dart';

import '../../core/l10n/tr.dart';
import '../../core/services/report_pdf_service.dart';
import '../../data/models/models.dart';
import '../adventure/labels.dart';
import '../badges/badge_providers.dart';

/// Laporan PDF lama (B11) dari data Perkembangan v2. `false` jika gagal.
Future<bool> exportGrowthReport({
  required BuildContext context,
  required ChildProfile child,
  required Map<String, int> totals,
  required ChildAchievements achievements,
  required int streak,
  required String period,
  required DateTime since,
}) async {
  final lang = MiroLocaleScope.langOf(context);
  final data = ProgressReportData(
    childName: child.name,
    level: child.level.level,
    totalXp: child.totalXp,
    currentStreak: streak,
    skillScores: {
      for (final e in totals.entries) e.key: e.value * 1.0,
    },
    achievements: [
      for (final c in achievements.certificates)
        {
          'title': context.tr(
            'cert.name',
            args: {'role': context.roleFull(c.roleId)},
          ),
          'unlockedAt': c.earnedAt,
        },
    ],
    missionHistory: [
      for (final l in achievements.logs)
        if (l.completedAt != null && !l.completedAt!.isBefore(since))
          {
            'roleId': l.roleId,
            'completedAt': l.completedAt,
            'xp': l.earnedXp,
            'skills': [
              for (final k in l.earnedSkills.keys) context.skillLabel(k),
            ],
          },
    ],
    periodLabel: period,
  );
  try {
    await exportProgressReportPdf(data: data, lang: lang);
    return true;
  } catch (_) {
    return false;
  }
}
