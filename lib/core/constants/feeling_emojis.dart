/// Skala 5 emoji perasaan (indeks 0..4) yang dipakai di refleksi misi.
///
/// Dulu daftar ini ditulis ulang di 2 file: mission_reflection_screen.dart
/// (buat NGISI perasaan) dan mission_journal_screen.dart (buat NAMPILIN
/// balik perasaan yang udah diisi). Karena angka yang kesimpen di database
/// (`reflections.parent_feeling`/`child_feeling`) itu INDEKS ke daftar ini,
/// dua daftar yang kepisah = bom waktu: begitu salah satunya diubah
/// urutannya, emoji yang ditampilin nggak nyambung lagi sama yang dipilih.
@Deprecated('Pakai FeelingFace(level: feelingLevelFromIndex(i)). Dihapus di Fase 9.')
const List<String> kFeelingEmojis = ["😞", "😐", "🙂", "😀", "🤩"];

/// Emoji buat satu nilai perasaan, aman dari indeks di luar jangkauan
/// (mis. data lama/rusak).
@Deprecated('Pakai FeelingFace(level: feelingLevelFromIndex(i)). Dihapus di Fase 9.')
String feelingEmoji(int? index) {
  if (index == null || index < 0 || index >= kFeelingEmojis.length) return '❓';
  return kFeelingEmojis[index];
}

/// Level `FeelingFace` (1..5) untuk indeks perasaan yang tersimpan di
/// `reflections.parent_feeling`/`child_feeling` (0..4). Indeks rusak atau
/// kosong = `null` (wajah tidak ditampilkan).
int? feelingLevelFromIndex(int? index) =>
    (index == null || index < 0 || index > 4) ? null : index + 1;

/// Kebalikan [feelingLevelFromIndex]: nilai yang disimpan ke database.
int feelingIndexFromLevel(int level) => (level - 1).clamp(0, 4);
