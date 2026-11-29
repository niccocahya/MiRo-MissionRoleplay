import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models/models.dart';
import '../../data/repositories/account_actions.dart';
import '../../data/repositories/class_repository.dart';
import '../../data/repositories/companion_repository.dart';
import '../../data/repositories/phase5_repositories.dart';
import '../../data/repositories/repositories.dart';
import '../../data/repositories/supabase_repositories.dart';

/// Provider data v2 (ARCHITECTURE §4). Repository bisa ditimpa dengan versi
/// Fake lewat `ProviderScope(overrides: …)` di tes, golden, dan galeri.

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => SupabaseAccountRepository(),
);

final childRepositoryProvider = Provider<ChildRepository>(
  (ref) => SupabaseChildRepository(),
);

final missionRepositoryProvider = Provider<MissionRepository>(
  (ref) => SupabaseMissionRepository(
    accounts: ref.watch(accountRepositoryProvider),
    children: ref.watch(childRepositoryProvider),
  ),
);

/// Akun yang sedang masuk (`parents`), atau `null`.
final accountProvider = FutureProvider<Account?>(
  (ref) => ref.watch(accountRepositoryProvider).currentAccount(),
);

/// Anak-anak akun (kosong untuk akun guru).
final childrenProvider = FutureProvider<List<ChildProfile>>(
  (ref) => ref.watch(childRepositoryProvider).children(),
);

/// Pilihan di switcher top bar (19): satu anak, atau semua anak.
sealed class ActiveProfile {
  const ActiveProfile();
}

class ActiveChild extends ActiveProfile {
  const ActiveChild(this.childId);
  final String childId;

  @override
  bool operator ==(Object other) =>
      other is ActiveChild && other.childId == childId;

  @override
  int get hashCode => childId.hashCode;
}

class AllChildren extends ActiveProfile {
  const AllChildren();

  @override
  bool operator ==(Object other) => other is AllChildren;

  @override
  int get hashCode => 0;
}

/// Anak aktif, disimpan di `shared_preferences` (ARCHITECTURE §4). Default:
/// anak pertama. Jika anak yang tersimpan sudah dihapus, kembali ke anak
/// pertama.
class ActiveProfileNotifier extends AsyncNotifier<ActiveProfile?> {
  static const _key = 'active_profile';
  static const _all = '*all*';

  @override
  Future<ActiveProfile?> build() async {
    final kids = await ref.watch(childrenProvider.future);
    if (kids.isEmpty) return null;
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    if (saved == _all && kids.length > 1) return const AllChildren();
    if (saved != null && kids.any((k) => k.id == saved)) {
      return ActiveChild(saved);
    }
    return ActiveChild(kids.first.id);
  }

  Future<void> select(ActiveProfile profile) async {
    state = AsyncData(profile);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      switch (profile) {
        ActiveChild(:final childId) => childId,
        AllChildren() => _all,
      },
    );
  }
}

final activeProfileProvider =
    AsyncNotifierProvider<ActiveProfileNotifier, ActiveProfile?>(
  ActiveProfileNotifier.new,
);

/// Anak-anak yang sedang aktif (satu, atau semua untuk "Semua anak").
final activeChildrenProvider = FutureProvider<List<ChildProfile>>((ref) async {
  final kids = await ref.watch(childrenProvider.future);
  final active = await ref.watch(activeProfileProvider.future);
  return switch (active) {
    ActiveChild(:final childId) => kids.where((k) => k.id == childId).toList(),
    AllChildren() => kids,
    null => const [],
  };
});

final momentRepositoryProvider = Provider<MomentRepository>(
  (ref) => SupabaseMomentRepository(),
);

/// Misi selesai dan Sempurna untuk anak-anak aktif.
class MissionProgress {
  const MissionProgress({
    required this.childIds,
    this.completed = const {},
    this.perfect = const {},
  });

  final List<String> childIds;
  final Map<String, Set<String>> completed;
  final Map<String, Set<String>> perfect;

  /// Anak yang sudah menyelesaikan [missionId].
  List<String> doneBy(String missionId) => [
        for (final id in childIds)
          if (completed[id]?.contains(missionId) ?? false) id,
      ];

  /// Profil "Semua anak": status mengikuti anak yang paling tertinggal
  /// (HANDOFF 2 edge case), jadi selesai hanya jika semua sudah.
  bool isDone(String missionId) =>
      childIds.isNotEmpty && doneBy(missionId).length == childIds.length;

  bool isPerfect(String missionId) =>
      childIds.isNotEmpty &&
      childIds.every((id) => perfect[id]?.contains(missionId) ?? false);

  /// Belum ada satu pun misi selesai (Beranda pengguna baru, 48).
  bool get isNewUser => childIds.every((id) => completed[id]?.isEmpty ?? true);
}

final missionProgressProvider = FutureProvider<MissionProgress>((ref) async {
  final account = await ref.watch(accountProvider.future);
  if (account?.isTeacher ?? false) {
    // Guru: "peserta" = kelas aktif; misi selesai = sesi kelas (Fase 7).
    final classId = await ref.watch(activeClassIdProvider.future);
    if (classId == null) return const MissionProgress(childIds: []);
    final runs = await ref.watch(classRepositoryProvider).runs(classId);
    return MissionProgress(
      childIds: [classId],
      completed: {
        classId: {for (final r in runs) r.missionId},
      },
    );
  }
  final kids = await ref.watch(activeChildrenProvider.future);
  final repo = ref.watch(missionRepositoryProvider);
  final ids = [for (final k in kids) k.id];
  final results = await Future.wait([
    repo.completedMissionIds(ids),
    repo.perfectMissionIds(ids),
  ]);
  return MissionProgress(
    childIds: ids,
    completed: results[0],
    perfect: results[1],
  );
});

/// Kelas akun Guru (kosong untuk orang tua).
final classesProvider = FutureProvider<ClassState>(
  (ref) => ref.watch(classRepositoryProvider).classes(),
);

/// Kelas aktif Guru (52), disimpan di perangkat. Default kelas pertama.
class ActiveClassNotifier extends AsyncNotifier<String?> {
  static const _key = 'active_class';

  @override
  Future<String?> build() async {
    final classes = (await ref.watch(classesProvider.future)).classes;
    if (classes.isEmpty) return null;
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    return classes.any((c) => c.id == saved) ? saved : classes.first.id;
  }

  Future<void> select(String id) async {
    state = AsyncData(id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, id);
  }
}

final activeClassIdProvider =
    AsyncNotifierProvider<ActiveClassNotifier, String?>(
  ActiveClassNotifier.new,
);

final activeClassProvider = FutureProvider<Classroom?>((ref) async {
  final id = await ref.watch(activeClassIdProvider.future);
  final classes = (await ref.watch(classesProvider.future)).classes;
  return classes.where((c) => c.id == id).firstOrNull;
});

/// Jam app; ditimpa di tes dan golden agar tanggal tetap.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final memoryRepositoryProvider =
    Provider<MemoryRepository>((ref) => SupabaseMemoryRepository());

final challengeRepositoryProvider = Provider<ChallengeRepository>(
  (ref) => SupabaseChallengeRepository(
    children: ref.watch(childRepositoryProvider),
  ),
);

final progressRepositoryProvider =
    Provider<ProgressRepository>((ref) => SupabaseProgressRepository());

/// Semua momen berfoto milik semua anak akun (09).
final momentsProvider = FutureProvider<List<Moment>>((ref) async {
  final kids = await ref.watch(childrenProvider.future);
  return ref
      .watch(memoryRepositoryProvider)
      .moments([for (final k in kids) k.id]);
});

final accountActionsProvider =
    Provider<AccountActions>((ref) => SupabaseAccountActions());

final companionRepositoryProvider =
    Provider<CompanionRepository>((ref) => SupabaseCompanionRepository());

final classRepositoryProvider =
    Provider<ClassRepository>((ref) => SupabaseClassRepository());
