import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models/models.dart';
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
