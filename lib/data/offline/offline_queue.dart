import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../repositories/repositories.dart';

/// Sesi misi yang selesai tanpa jaringan (PERFORMANCE §7, layar 50).
/// Metadata di `shared_preferences`, foto sebagai file di folder dokumen app.
/// Tanpa data sensitif tambahan: hanya id, angka, dan catatan refleksi yang
/// memang akan diunggah.
class PendingRun {
  const PendingRun({
    required this.runId,
    required this.missionId,
    required this.roleId,
    required this.childIds,
    required this.startedAt,
    required this.completedAt,
    required this.photoPaths,
    this.parentFeeling,
    this.childFeelings = const {},
    this.note = '',
    this.classroomId,
    this.attendees = 0,
    this.groups,
    this.attempts = 0,
  });

  final String runId;
  final String missionId;
  final String roleId;
  final List<String> childIds;
  final DateTime startedAt;
  final DateTime completedAt;
  final List<String> photoPaths;
  final int? parentFeeling;
  final Map<String, int> childFeelings;
  final String note;
  final String? classroomId;
  final int attendees;
  final int? groups;
  final int attempts;

  RunReflection get reflection => RunReflection(
        parentFeeling: parentFeeling,
        childFeelings: childFeelings,
        note: note,
      );

  PendingRun retried() => PendingRun(
        runId: runId,
        missionId: missionId,
        roleId: roleId,
        childIds: childIds,
        startedAt: startedAt,
        completedAt: completedAt,
        photoPaths: photoPaths,
        parentFeeling: parentFeeling,
        childFeelings: childFeelings,
        note: note,
        classroomId: classroomId,
        attendees: attendees,
        groups: groups,
        attempts: attempts + 1,
      );

  Map<String, Object?> toJson() => {
        'run_id': runId,
        'mission_id': missionId,
        'role_id': roleId,
        'child_ids': childIds,
        'started_at': startedAt.toUtc().toIso8601String(),
        'completed_at': completedAt.toUtc().toIso8601String(),
        'photos': photoPaths,
        'parent_feeling': parentFeeling,
        'child_feelings': childFeelings,
        'note': note,
        'classroom_id': classroomId,
        'attendees': attendees,
        'groups': groups,
        'attempts': attempts,
      };

  static PendingRun? fromJson(Object? v) {
    try {
      final j = v! as Map<String, dynamic>;
      return PendingRun(
        runId: j['run_id'] as String,
        missionId: j['mission_id'] as String,
        roleId: j['role_id'] as String,
        childIds: (j['child_ids'] as List).cast<String>(),
        startedAt: DateTime.parse(j['started_at'] as String),
        completedAt: DateTime.parse(j['completed_at'] as String),
        photoPaths: (j['photos'] as List).cast<String>(),
        parentFeeling: j['parent_feeling'] as int?,
        childFeelings:
            (j['child_feelings'] as Map? ?? const {}).cast<String, int>(),
        note: j['note'] as String? ?? '',
        classroomId: j['classroom_id'] as String?,
        attendees: j['attendees'] as int? ?? 0,
        groups: j['groups'] as int?,
        attempts: j['attempts'] as int? ?? 0,
      );
    } catch (_) {
      return null; // data rusak dibuang (QA §4)
    }
  }
}

/// Penyimpanan antrean di perangkat.
abstract interface class OfflineQueue {
  Future<List<PendingRun>> all();
  Future<void> save(PendingRun run, List<Uint8List> photos);
  Future<void> update(PendingRun run);
  Future<void> remove(String runId);
  Future<Uint8List?> readPhoto(String path);
}

class DeviceOfflineQueue implements OfflineQueue {
  static const _key = 'offline_runs';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<void> _write(List<PendingRun> runs) async => (await _prefs).setString(
        _key,
        jsonEncode([for (final r in runs) r.toJson()]),
      );

  @override
  Future<List<PendingRun>> all() async {
    final raw = (await _prefs).getString(_key);
    if (raw == null) return const [];
    try {
      return [
        for (final e in jsonDecode(raw) as List)
          if (PendingRun.fromJson(e) case final r?) r,
      ];
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> save(PendingRun run, List<Uint8List> photos) async {
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/pending');
    await folder.create(recursive: true);
    final paths = <String>[];
    for (var i = 0; i < photos.length; i++) {
      final f = File('${folder.path}/${run.runId}_$i.jpg');
      await f.writeAsBytes(photos[i], flush: true);
      paths.add(f.path);
    }
    final stored = PendingRun.fromJson({...run.toJson(), 'photos': paths})!;
    final runs = [
      for (final r in await all())
        if (r.runId != run.runId) r,
      stored,
    ];
    await _write(runs);
  }

  @override
  Future<void> update(PendingRun run) async => _write([
        for (final r in await all()) r.runId == run.runId ? run : r,
      ]);

  @override
  Future<void> remove(String runId) async {
    final runs = await all();
    for (final r in runs.where((r) => r.runId == runId)) {
      for (final p in r.photoPaths) {
        final f = File(p);
        if (f.existsSync()) await f.delete();
      }
    }
    await _write([
      for (final r in runs)
        if (r.runId != runId) r,
    ]);
  }

  @override
  Future<Uint8List?> readPhoto(String path) async {
    final f = File(path);
    return f.existsSync() ? f.readAsBytes() : null;
  }
}

/// Antrean di memori untuk tes.
class MemoryOfflineQueue implements OfflineQueue {
  final runs = <PendingRun>[];
  final photos = <String, Uint8List>{};

  @override
  Future<List<PendingRun>> all() async => List.of(runs);

  @override
  Future<void> save(PendingRun run, List<Uint8List> list) async {
    final paths = [
      for (var i = 0; i < list.length; i++) 'mem://${run.runId}/$i',
    ];
    for (var i = 0; i < list.length; i++) {
      photos[paths[i]] = list[i];
    }
    runs
      ..removeWhere((r) => r.runId == run.runId)
      ..add(PendingRun.fromJson({...run.toJson(), 'photos': paths})!);
  }

  @override
  Future<void> update(PendingRun run) async {
    final i = runs.indexWhere((r) => r.runId == run.runId);
    if (i >= 0) runs[i] = run;
  }

  @override
  Future<void> remove(String runId) async =>
      runs.removeWhere((r) => r.runId == runId);

  @override
  Future<Uint8List?> readPhoto(String path) async => photos[path];
}
