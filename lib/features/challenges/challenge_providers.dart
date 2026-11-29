import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/game/quests.dart';
import '../../core/providers/data_providers.dart';
import '../../core/utils/miro_date.dart';
import '../../data/repositories/phase5_repositories.dart';

DateTime _today(Ref ref) => MiroDate.dayOf(ref.read(clockProvider)());

/// Hitungan tantangan hari ini (10).
final questCountersProvider = FutureProvider<QuestCounters>((ref) {
  ref.watch(missionProgressProvider); // muat ulang setelah misi tersimpan
  return ref.watch(challengeRepositoryProvider).counters(_today(ref));
});

/// Tantangan hari ini untuk akun ini.
final todayQuestsProvider = FutureProvider<List<Quest>>((ref) async {
  final account = await ref.watch(accountProvider.future);
  final kids = await ref.watch(childrenProvider.future);
  return questsForDay(
    isTeacher: account?.isTeacher ?? false,
    childCount: kids.length,
  );
});

class ChestNotifier extends AsyncNotifier<ChestState> {
  @override
  Future<ChestState> build() =>
      ref.watch(challengeRepositoryProvider).chest(_today(ref));

  /// Buka peti; melempar AppException jika server menolak.
  Future<ChestState> open() async {
    final r =
        await ref.read(challengeRepositoryProvider).openChest(_today(ref));
    state = AsyncData(r);
    ref.invalidate(accountProvider); // saldo ikan / pembeku berubah
    return r;
  }
}

final chestProvider =
    AsyncNotifierProvider<ChestNotifier, ChestState>(ChestNotifier.new);
