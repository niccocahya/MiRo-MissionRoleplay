import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/providers/data_providers.dart';
import '../../data/models/models.dart';
import '../../data/offline/offline_queue.dart';
import '../../data/repositories/class_repository.dart';
import '../../data/repositories/repositories.dart';
import 'offline_sync.dart';

/// UUID v4 dari klien: membuat penyimpanan sesi idempoten (QA §5).
String newRunId([Random? random]) {
  final r = random ?? Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}

/// Satu sesi misi dari Pilih peserta (03) sampai Beranda (ARCHITECTURE §5).
class MissionRunDraft {
  const MissionRunDraft({
    required this.runId,
    required this.mission,
    required this.childIds,
    required this.startedAt,
    this.step = 0,
    this.toolsReady = const {},
    this.photos = const [],
    this.photoBlurred = const [],
    this.completedAt,
    this.reflection = const RunReflection(),
    this.preview,
    this.saved,
    this.classroomId,
    this.attendees = 0,
    this.groups,
    this.classResult,
    this.queuedOffline = false,
  });

  final String runId;
  final MissionData mission;
  final List<String> childIds;
  final DateTime startedAt;

  /// Indeks langkah yang sedang dimainkan.
  final int step;
  final Set<int> toolsReady;

  /// Foto yang sudah dikompres (07), maksimal 3. Hanya di memori.
  final List<Uint8List> photos;

  /// Per foto: wajah sudah diburamkan (Abadikan versi Guru 51).
  final List<bool> photoBlurred;

  /// Diisi saat langkah terakhir selesai.
  final DateTime? completedAt;
  final RunReflection reflection;

  /// Hasil hitungan untuk Perayaan (05), belum tersimpan.
  final MissionRunResult? preview;

  /// Hasil setelah tersimpan (dipakai 21 dan 31).
  final MissionRunResult? saved;

  /// Mode kelas (Guru, 13): kelas, jumlah hadir, jumlah kelompok. Tanpa
  /// data siswa; [childIds] kosong.
  final String? classroomId;
  final int attendees;
  final int? groups;
  final ClassRunResult? classResult;

  bool get isClass => classroomId != null;

  /// Tersimpan di antrean HP karena offline; diunggah otomatis nanti (50).
  final bool queuedOffline;

  MissionRunDraft copyWith({
    int? step,
    Set<int>? toolsReady,
    List<Uint8List>? photos,
    List<bool>? photoBlurred,
    DateTime? completedAt,
    RunReflection? reflection,
    MissionRunResult? preview,
    MissionRunResult? saved,
    ClassRunResult? classResult,
    bool? queuedOffline,
  }) =>
      MissionRunDraft(
        runId: runId,
        mission: mission,
        childIds: childIds,
        startedAt: startedAt,
        step: step ?? this.step,
        toolsReady: toolsReady ?? this.toolsReady,
        photos: photos ?? this.photos,
        photoBlurred: photoBlurred ?? this.photoBlurred,
        completedAt: completedAt ?? this.completedAt,
        reflection: reflection ?? this.reflection,
        preview: preview ?? this.preview,
        saved: saved ?? this.saved,
        classroomId: classroomId,
        attendees: attendees,
        groups: groups,
        classResult: classResult ?? this.classResult,
        queuedOffline: queuedOffline ?? this.queuedOffline,
      );

  MissionRunInput input({required bool hasReflection}) => MissionRunInput(
        runId: runId,
        mission: mission,
        childIds: childIds,
        startedAt: startedAt,
        completedAt: completedAt ?? DateTime.now(),
        photoCount: photos.length,
        hasReflection: hasReflection,
      );
}

/// Draf yang tersimpan di perangkat untuk "Lanjutkan misi?" (HANDOFF 4).
class SavedRun {
  const SavedRun({
    required this.runId,
    required this.missionId,
    required this.roleId,
    required this.childIds,
    required this.startedAt,
    required this.step,
  });

  final String runId;
  final String missionId;
  final String roleId;
  final List<String> childIds;
  final DateTime startedAt;
  final int step;
}

class MissionRunController extends Notifier<MissionRunDraft?> {
  static const _key = 'mission_run_draft';

  @override
  MissionRunDraft? build() => null;

  MissionRepository get _missions => ref.read(missionRepositoryProvider);

  void start(MissionData mission, List<String> childIds) {
    state = MissionRunDraft(
      runId: newRunId(),
      mission: mission,
      childIds: childIds,
      startedAt: ref.read(clockProvider)(),
    );
    _persist();
  }

  /// Mulai misi di kelas (13). Draf kelas tidak disimpan untuk dilanjutkan.
  void startClass(
    MissionData mission, {
    required String classroomId,
    required int attendees,
    int? groups,
  }) {
    state = MissionRunDraft(
      runId: newRunId(),
      mission: mission,
      childIds: const [],
      startedAt: ref.read(clockProvider)(),
      classroomId: classroomId,
      attendees: attendees,
      groups: groups,
    );
  }

  void resume(SavedRun saved, MissionData mission) {
    state = MissionRunDraft(
      runId: saved.runId,
      mission: mission,
      childIds: saved.childIds,
      startedAt: saved.startedAt,
      step: saved.step.clamp(0, max(0, mission.steps('id').length - 1)),
    );
  }

  void setStep(int step) {
    final s = state;
    if (s == null) return;
    state = s.copyWith(step: step);
    _persist();
  }

  void toggleTool(int index) {
    final s = state;
    if (s == null) return;
    final next = {...s.toolsReady};
    if (!next.remove(index)) next.add(index);
    state = s.copyWith(toolsReady: next);
  }

  /// Langkah terakhir selesai (04 → 07).
  void finishSteps() {
    final s = state;
    if (s == null || s.completedAt != null) return;
    state = s.copyWith(completedAt: ref.read(clockProvider)());
  }

  void addPhoto(Uint8List bytes, {bool blurred = false}) {
    final s = state;
    if (s == null || s.photos.length >= 3) return;
    state = s.copyWith(
      photos: [...s.photos, bytes],
      photoBlurred: [..._flags(s), blurred],
    );
  }

  /// Ganti foto (mis. setelah diburamkan manual).
  void replacePhoto(int index, Uint8List bytes, {bool blurred = true}) {
    final s = state;
    if (s == null || index < 0 || index >= s.photos.length) return;
    state = s.copyWith(
      photos: [...s.photos]..[index] = bytes,
      photoBlurred: [..._flags(s)]..[index] = blurred,
    );
  }

  List<bool> _flags(MissionRunDraft s) => [
        for (var i = 0; i < s.photos.length; i++)
          i < s.photoBlurred.length && s.photoBlurred[i],
      ];

  void removePhoto(int index) {
    final s = state;
    if (s == null || index < 0 || index >= s.photos.length) return;
    state = s.copyWith(
      photos: [...s.photos]..removeAt(index),
      photoBlurred: [..._flags(s)]..removeAt(index),
    );
  }

  void setReflection(RunReflection r) {
    final s = state;
    if (s == null) return;
    state = s.copyWith(reflection: r);
  }

  /// Hitung hasil untuk Perayaan (05) tanpa menyimpan.
  Future<MissionRunResult?> preview() async {
    final s = state;
    if (s == null) return null;
    if (s.preview != null) return s.preview;
    final result =
        await _missions.previewMissionRun(s.input(hasReflection: false));
    if (state?.runId == s.runId) state = state!.copyWith(preview: result);
    return result;
  }

  /// Simpan sesi, foto, dan refleksi (08 → 21/31/02). Aman diulang: id sesi
  /// sama, foto dan refleksi tidak dobel. Melempar [AppException] jika gagal.
  Future<MissionRunResult> commit() async {
    final s = state;
    if (s == null) throw const AppException(AppErrorCode.notFound);
    try {
      return await _commitOnline(s);
    } on AppException catch (e) {
      if (e.code != AppErrorCode.offline) rethrow;
      return _queue(s);
    }
  }

  /// Offline: simpan ke antrean HP, lanjutkan seperti tersimpan (50).
  Future<MissionRunResult> _queue(MissionRunDraft s) async {
    final result = s.preview ??
        await ref.read(missionRepositoryProvider).previewMissionRun(
              s.input(hasReflection: !s.reflection.isEmpty),
            );
    await ref.read(offlineSyncProvider.notifier).enqueue(
          PendingRun(
            runId: s.runId,
            missionId: s.mission.id,
            roleId: s.mission.roleId,
            childIds: s.childIds,
            startedAt: s.startedAt,
            completedAt: s.completedAt ?? ref.read(clockProvider)(),
            photoPaths: const [],
            parentFeeling: s.reflection.parentFeeling,
            childFeelings: s.reflection.childFeelings,
            note: s.reflection.note,
            classroomId: s.classroomId,
            attendees: s.attendees,
            groups: s.groups,
          ),
          s.photos,
        );
    state = s.copyWith(saved: result, queuedOffline: true);
    await clearSaved();
    return result;
  }

  Future<MissionRunResult> _commitOnline(MissionRunDraft s) async {
    final hasReflection = !s.reflection.isEmpty;
    if (s.isClass) return _commitClass(s);
    final result = s.saved ??
        await _missions.completeMissionRun(
          s.input(hasReflection: hasReflection),
        );
    state = s.copyWith(saved: result);
    final moments = ref.read(momentRepositoryProvider);
    if (s.photos.isNotEmpty) {
      await moments.savePhotos(
        runId: s.runId,
        logIds: result.logIds,
        photos: s.photos,
      );
    }
    if (hasReflection) {
      await moments.saveReflection(
        runId: s.runId,
        logIds: result.logIds,
        reflection: s.reflection,
      );
    }
    await clearSaved();
    ref.invalidate(childrenProvider);
    ref.invalidate(accountProvider);
    ref.invalidate(missionProgressProvider);
    return result;
  }

  Future<MissionRunResult> _commitClass(MissionRunDraft s) async {
    final preview = s.preview ?? await this.preview();
    final cls = s.classResult ??
        await ref.read(classRepositoryProvider).completeRun(
              ClassRunInput(
                runId: s.runId,
                classroomId: s.classroomId!,
                mission: s.mission,
                startedAt: s.startedAt,
                completedAt: s.completedAt ?? ref.read(clockProvider)(),
                attendees: s.attendees,
                groups: s.groups,
                photoCount: s.photos.length,
                teacherFeeling: s.reflection.parentFeeling,
              ),
            );
    final result = preview!;
    state = s.copyWith(saved: result, classResult: cls);
    if (s.photos.isNotEmpty) {
      await ref.read(momentRepositoryProvider).savePhotos(
            runId: s.runId,
            logIds: const {},
            photos: s.photos,
          );
    }
    ref.invalidate(classesProvider);
    ref.invalidate(missionProgressProvider);
    return result;
  }

  /// Keluar dari misi tanpa menyimpan (33) atau selesai di Beranda.
  Future<void> discard() async {
    state = null;
    await clearSaved();
  }

  Future<void> _persist() async {
    final s = state;
    if (s == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        'run_id': s.runId,
        'mission_id': s.mission.id,
        'role_id': s.mission.roleId,
        'child_ids': s.childIds,
        'started_at': s.startedAt.toUtc().toIso8601String(),
        'step': s.step,
      }),
    );
  }

  static Future<void> clearSaved() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  /// Draf misi yang belum selesai, atau `null`. Data rusak dibuang (QA §4).
  static Future<SavedRun?> loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return null;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final childIds = (j['child_ids'] as List).cast<String>();
      if (childIds.isEmpty) throw const FormatException();
      return SavedRun(
        runId: j['run_id'] as String,
        missionId: j['mission_id'] as String,
        roleId: j['role_id'] as String,
        childIds: childIds,
        startedAt: DateTime.parse(j['started_at'] as String),
        step: (j['step'] as num).toInt(),
      );
    } catch (_) {
      await prefs.remove(_key);
      return null;
    }
  }
}

final missionRunProvider =
    NotifierProvider<MissionRunController, MissionRunDraft?>(
  MissionRunController.new,
);
