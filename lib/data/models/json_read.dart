/// Pembaca nilai JSON yang tahan data lama (QA §3).
///
/// Baris dari Supabase bisa berisi `null`, angka sebagai teks ("15"),
/// desimal ("15.0"), atau teks yang memuat angka ("15 menit"). Semua model
/// membaca lewat fungsi di sini, tidak pernah `as String` atau `!` langsung
/// pada data dari database.
library;

int readInt(Object? v, {int fallback = 0}) {
  if (v is int) return v;
  if (v is num) return v.round();
  if (v is String) {
    final t = v.trim();
    return int.tryParse(t) ?? double.tryParse(t)?.round() ?? fallback;
  }
  return fallback;
}

int? readIntOrNull(Object? v) {
  if (v == null) return null;
  final sentinel = -0x7fffffff;
  final n = readInt(v, fallback: sentinel);
  return n == sentinel ? null : n;
}

/// Angka pertama di dalam teks ("15 menit" → 15, "10-15 mnt" → 10).
int? firstIntIn(Object? v) {
  if (v is num) return v.round();
  if (v is! String) return null;
  final m = RegExp(r'\d+').firstMatch(v);
  return m == null ? null : int.parse(m.group(0)!);
}

String readString(Object? v, {String fallback = ''}) {
  if (v == null) return fallback;
  if (v is String) return v;
  return v.toString();
}

String? readStringOrNull(Object? v) {
  if (v == null) return null;
  final s = v is String ? v : v.toString();
  return s.isEmpty ? null : s;
}

bool readBool(Object? v, {bool fallback = false}) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) {
    final t = v.trim().toLowerCase();
    if (t == 'true' || t == 't' || t == '1' || t == 'yes') return true;
    if (t == 'false' || t == 'f' || t == '0' || t == 'no') return false;
  }
  return fallback;
}

DateTime? readDate(Object? v) {
  if (v is DateTime) return v;
  if (v is String && v.isNotEmpty) return DateTime.tryParse(v);
  return null;
}

/// Daftar teks dari list campuran (`null` dan elemen kosong dibuang).
List<String> readStringList(Object? v) {
  if (v is List) {
    return [
      for (final e in v)
        if (e != null && e.toString().trim().isNotEmpty) e.toString().trim(),
    ];
  }
  if (v is String && v.trim().isNotEmpty) {
    // Data lama kadang menyimpan "a, b, c" sebagai satu teks.
    return v
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }
  return const [];
}

/// Map kunci → int (mis. `skills_reward` {"motoric": "3"}).
Map<String, int> readIntMap(Object? v) {
  if (v is! Map) return const {};
  final out = <String, int>{};
  v.forEach((k, val) {
    if (k == null) return;
    out[k.toString()] = readInt(val);
  });
  return out;
}
