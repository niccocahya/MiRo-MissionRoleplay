import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/data_providers.dart';
import '../../data/offline/offline_queue.dart';
import '../../data/repositories/class_repository.dart';
import '../../data/repositories/repositories.dart';

final offlineQueueProvider =
    Provider<OfflineQueue>((ref) => DeviceOfflineQueue());

class SyncState {
  const SyncState({
    this.pending = 0,
    this.offline = false,
    this.syncing = false,
  });

  /// Sesi yang menunggu diunggah.
  final int pending;

  /// Permintaan terakhir gagal karena jaringan (banner 50).
  final bool offline;
  final bool syncing;
}

/// Unggah ulang sesi offline (PERFORMANCE §7) dengan jeda bertahap.
/// Idempoten: run id sama tidak pernah menyimpan dua kali di server.
class OfflineSyncController extends Notifier<SyncState> {
  static const backoff = [
    Duration(seconds: 5),
    Duration(seconds: 30),
    Duration(minutes: 2),
    Duration(minutes: 10),
  ];

  Timer? _timer;

  @override
  SyncState build() {
    ref.onDispose(() => _timer?.cancel());
    Future.microtask(_count);
    return const SyncState();
  }

  Future<void> _count() async {
    final n = (await ref.read(offlineQueueProvider).all()).length;
    state =
        SyncState(pending: n, offline: state.offline, syncing: state.syncing);
  }

  /// Simpan sesi ke antrean (dipanggil saat penyimpanan gagal karena offline).
  Future<void> enqueue(PendingRun run, List<Uint8List> photos) async {
    await ref.read(offlineQueueProvider).save(run, photos);
    state = const SyncState(offline: true);
    await _count();
    _schedule(0);
  }

  void _schedule(int attempts) {
    _timer?.cancel();
    final wait = backoff[attempts.clamp(0, backoff.length - 1)];
    _timer = Timer(wait, syncNow);
  }

  /// Coba unggah semua sesi tertunda. `true` jika antrean kosong.
  Future<bool> syncNow() async {
    if (state.syncing) return false;
    final queue = ref.read(offlineQueueProvider);
    final runs = await queue.all();
    if (runs.isEmpty) {
      state = const SyncState();
      return true;
    }
    state =
        SyncState(pending: runs.length, offline: state.offline, syncing: true);
    for (final r in runs) {
      try {
        await _upload(r, queue);
        await queue.remove(r.runId);
      } on AppException catch (e) {
        if (e.code != AppErrorCode.offline) {
          // Bukan masalah jaringan: coba lagi nanti tanpa memblokir yang lain.
          await queue.update(r.retried());
          continue;
        }
        await queue.update(r.retried());
        state = SyncState(pending: runs.length, offline: true);
        await _count();
        _schedule(r.attempts + 1);
        return false;
      }
    }
    ref.invalidate(missionProgressProvider);
    ref.invalidate(childrenProvider);
    ref.invalidate(momentsProvider);
    state = const SyncState();
    await _count();
    return state.pending == 0;
  }

  Future<void> _upload(PendingRun r, OfflineQueue queue) async {
    final missions =
        await ref.read(missionRepositoryProvider).missionsForRole(r.roleId);
    final mission = missions.where((m) => m.id == r.missionId).firstOrNull;
    if (mission == null) throw const AppException(AppErrorCode.notFound);
    final photos = <Uint8List>[
      for (final p in r.photoPaths)
        if (await queue.readPhoto(p) case final b?) b,
    ];
    var logIds = const <String, String>{};
    if (r.classroomId != null) {
      await ref.read(classRepositoryProvider).completeRun(
            ClassRunInput(
              runId: r.runId,
              classroomId: r.classroomId!,
              mission: mission,
              startedAt: r.startedAt,
              completedAt: r.completedAt,
              attendees: r.attendees,
              groups: r.groups,
              photoCount: photos.length,
              teacherFeeling: r.parentFeeling,
            ),
          );
    } else {
      final result =
          await ref.read(missionRepositoryProvider).completeMissionRun(
                MissionRunInput(
                  runId: r.runId,
                  mission: mission,
                  childIds: r.childIds,
                  startedAt: r.startedAt,
                  completedAt: r.completedAt,
                  photoCount: photos.length,
                  hasReflection: !r.reflection.isEmpty,
                ),
              );
      logIds = result.logIds;
    }
    final moments = ref.read(momentRepositoryProvider);
    if (photos.isNotEmpty) {
      await moments.savePhotos(runId: r.runId, logIds: logIds, photos: photos);
    }
    if (r.classroomId == null && !r.reflection.isEmpty) {
      await moments.saveReflection(
        runId: r.runId,
        logIds: logIds,
        reflection: r.reflection,
      );
    }
  }

  /// Permintaan berhasil lagi: banner offline hilang.
  void markOnline() {
    if (state.offline) {
      state = SyncState(pending: state.pending, syncing: state.syncing);
    }
  }
}

final offlineSyncProvider = NotifierProvider<OfflineSyncController, SyncState>(
  OfflineSyncController.new,
);
