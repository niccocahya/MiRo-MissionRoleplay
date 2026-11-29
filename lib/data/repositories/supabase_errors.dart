import 'package:supabase_flutter/supabase_flutter.dart';

/// Error PostgREST/Postgres yang berarti "tabel/kolom/fungsi/relasi belum
/// ada" (migrasi v2 belum diterapkan). Pemanggil lalu memakai jalur lama.
///
/// - `42P01`/`PGRST205`: tabel tidak ada (PostgREST baru memakai PGRST205)
/// - `42703`/`PGRST204`: kolom tidak ada
/// - `42883`/`PGRST202`: fungsi RPC tidak ada
/// - `PGRST200`: relasi untuk embed tidak ada
bool isMissingSchemaError(Object e) =>
    e is PostgrestException &&
    const {
      '42P01',
      'PGRST205',
      '42703',
      'PGRST204',
      '42883',
      'PGRST202',
      'PGRST200',
    }.contains(e.code);
