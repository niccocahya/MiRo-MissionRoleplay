/// Status kartu misi di timeline Beranda (DESIGN_SYSTEM §7.12). Fungsi
/// murni.
enum MissionRowState { done, perfect, active, locked }

/// Misi pertama yang belum selesai = aktif; sesudahnya terkunci. Misi yang
/// sudah selesai tetap selesai walau urutannya melompat (data lama). Misi
/// Puncak ada di akhir, jadi baru aktif setelah semua misi lain selesai.
List<MissionRowState> missionStates({
  required List<String> missionIds,
  required bool Function(String id) isDone,
  required bool Function(String id) isPerfect,
}) {
  var activeGiven = false;
  final out = <MissionRowState>[];
  for (final id in missionIds) {
    if (isDone(id)) {
      out.add(isPerfect(id) ? MissionRowState.perfect : MissionRowState.done);
    } else if (!activeGiven) {
      activeGiven = true;
      out.add(MissionRowState.active);
    } else {
      out.add(MissionRowState.locked);
    }
  }
  return out;
}

/// Syarat Misi Puncak yang belum terpenuhi (47): jumlah misi biasa yang
/// belum selesai.
int capstoneMissionsLeft({
  required List<String> regularMissionIds,
  required bool Function(String id) isDone,
}) =>
    regularMissionIds.where((id) => !isDone(id)).length;
