import '../../core/game/quests.dart';
import '../models/models.dart';
import 'fake_repositories.dart';
import 'phase5_repositories.dart';
import 'repositories.dart';

/// Momen contoh mockup 09 (foto = aset lokal `asset:` agar golden stabil).
List<Moment> demoMoments(FakeData d) {
  Moment m(
    String id,
    String mission,
    String role,
    int daysAgo,
    List<String> kids, {
    int photos = 1,
    String? note,
  }) =>
      Moment(
        id: id,
        missionId: mission,
        roleId: role,
        completedAt: d.now.subtract(Duration(days: daysAgo, hours: 1)),
        childIds: kids,
        photoUrls: [
          for (var i = 0; i < photos; i++)
            i == 0 && role == 'chef'
                ? 'asset:assets/mascot/maro-cooking.webp'
                : 'asset:assets/mascot/maro-$role-win.webp',
        ],
        note: note,
        xp: 25,
        skills: const {'motoric': 3, 'cognitive': 2},
      );
  return [
    m(
      'r1',
      'chef_2',
      'chef',
      1,
      ['child-rafi', 'child-nara'],
      photos: 2,
      note: 'Aku mau bikin lagi buat Ayah!',
    ),
    m('r2', 'doctor_1', 'doctor', 3, ['child-rafi']),
    m('r3', 'artist_2', 'artist', 5, ['child-nara']),
    m('r4', 'chef_1', 'chef', 8, ['child-rafi', 'child-dimas'], photos: 3),
    m('r5', 'athlete_1', 'athlete', 12, ['child-dimas']),
  ];
}

class FakeMemoryRepository implements MemoryRepository {
  FakeMemoryRepository(this.data, {this.empty = false});

  final FakeData data;
  final bool empty;

  @override
  Future<List<Moment>> moments(List<String> childIds) async => empty
      ? const []
      : [
          for (final m in demoMoments(data))
            if (m.childIds.any(childIds.contains)) m,
        ];
}

class FakeChallengeRepository implements ChallengeRepository {
  FakeChallengeRepository(
    this.data, {
    this.counters_ = const QuestCounters(
      missions: 1,
      photos: 1,
      togetherSessions: 0,
    ),
  });

  final FakeData data;
  QuestCounters counters_;
  ChestState _chest = const ChestState();

  @override
  Future<QuestCounters> counters(DateTime today) async => counters_;

  @override
  Future<ChestState> chest(DateTime today) async => _chest;

  @override
  Future<ChestState> openChest(DateTime today) async {
    if (_chest.opened) throw const AppException(AppErrorCode.quota);
    _chest = const ChestState(opened: true, fish: 25);
    data.account = _withFish(data.account, data.account.fish + 25);
    return _chest;
  }

  @override
  Future<void> buyFreeze() async {
    final a = data.account;
    if (a.fish < 100 || a.streakFreezes >= 2) {
      throw const AppException(AppErrorCode.quota);
    }
    data.account = Account(
      id: a.id,
      name: a.name,
      email: a.email,
      type: a.type,
      plan: a.plan,
      dailyGoalMinutes: a.dailyGoalMinutes,
      fish: a.fish - 100,
      streakFreezes: a.streakFreezes + 1,
      honorific: a.honorific,
      languageCode: a.languageCode,
    );
  }

  Account _withFish(Account a, int fish) => Account(
        id: a.id,
        name: a.name,
        email: a.email,
        type: a.type,
        plan: a.plan,
        dailyGoalMinutes: a.dailyGoalMinutes,
        fish: fish,
        streakFreezes: a.streakFreezes,
        honorific: a.honorific,
        languageCode: a.languageCode,
      );
}

class FakeProgressRepository implements ProgressRepository {
  FakeProgressRepository(this.data);

  final FakeData data;

  @override
  Future<Map<String, int>> skillTotals(String childId) async => const {
        'cognitive': 18,
        'empathy': 11,
        'creativity': 14,
        'literacy': 8,
        'motoric': 22,
      };

  @override
  Future<List<MissionLog>> logs(String childId) async => [
        for (final (i, id)
            in (data.completed[childId] ?? const <String>{}).indexed)
          MissionLog(
            id: 'log-$childId-$id',
            childId: childId,
            missionId: id,
            roleId: id.split('_').first,
            completed: true,
            completedAt: data.now.subtract(Duration(days: i * 4 + 1)),
            earnedXp: 25,
            earnedSkills: const {'motoric': 3, 'cognitive': 2},
          ),
      ];

  @override
  Future<Set<String>> legacyCertificateRoles(String childId) async =>
      childId == 'child-rafi' ? {'doctor'} : const {};
}
