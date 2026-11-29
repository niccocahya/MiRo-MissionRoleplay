import 'package:miro_app/core/game/quests.dart';
import 'package:miro_app/data/repositories/fake_phase5.dart';
import 'package:miro_app/data/repositories/fake_repositories.dart';
import 'package:miro_app/features/badges/badge_providers.dart';
import 'package:miro_app/features/badges/badges_page.dart';
import 'package:miro_app/features/badges/certificate_page.dart';
import 'package:miro_app/features/challenges/challenges_page.dart';
import 'package:miro_app/features/growth/growth_page.dart';
import 'package:miro_app/features/memories/collage_page.dart';
import 'package:miro_app/features/memories/memories_page.dart';
import 'package:miro_app/features/memories/moment_detail_page.dart';

import '../../helpers/golden.dart';
import '../adventure/adventure_golden_test.dart' show adventureOverrides;

void main() {
  const dir = '../../goldens/memories';
  final data = FakeData();
  final rafi = data.children.first;
  final overrides = adventureOverrides(data);

  goldenMatrix(
    '09-memori',
    () => const MemoriesPage(),
    goldensDir: dir,
    overrides: overrides,
  );
  goldenMatrix(
    '49-memori-kosong',
    () => const MemoriesPage(),
    goldensDir: dir,
    overrides: adventureOverrides(
      FakeData(),
      memory: FakeMemoryRepository(FakeData(), empty: true),
    ),
  );
  goldenMatrix(
    '34-detail-momen',
    () => MomentDetailPage(moment: demoMoments(data).first),
    goldensDir: dir,
    overrides: overrides,
  );
  goldenMatrix(
    '35-kolase',
    () => CollagePage(month: DateTime.utc(2026, 11)),
    goldensDir: dir,
    overrides: overrides,
  );
  goldenMatrix(
    '10-tantangan',
    () => const ChallengesPage(),
    goldensDir: dir,
    overrides: adventureOverrides(
      FakeData(),
      challenge: FakeChallengeRepository(
        FakeData(),
        counters_: const QuestCounters(
          missions: 1,
          photos: 1,
          togetherSessions: 1,
          rolesThisWeek: 2,
        ),
      ),
    ),
  );
  goldenMatrix(
    '22-lencana',
    () => BadgesPage(child: rafi),
    goldensDir: dir,
    overrides: overrides,
  );
  goldenMatrix(
    '32-sertifikat',
    () => CertificatePage(
      child: rafi,
      cert: CertificateInfo(
        roleId: 'chef',
        missions: 5,
        earnedAt: DateTime.utc(2026, 11, 30, 3),
        peakTitleId: 'Piknik Koki',
        peakTitleEn: 'Chef Picnic',
      ),
    ),
    goldensDir: dir,
    overrides: overrides,
  );
  goldenMatrix(
    '20-perkembangan',
    () => GrowthPage(child: rafi),
    goldensDir: dir,
    overrides: overrides,
  );
}
