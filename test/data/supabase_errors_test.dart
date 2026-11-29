import 'package:flutter_test/flutter_test.dart';
import 'package:miro_app/data/repositories/supabase_errors.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('skema v2 yang belum ada dikenali (produksi sebelum migrasi)', () {
    // PGRST205: tabel tidak ada di PostgREST baru. Tanpa ini Beranda gagal
    // memuat misi karena `mission_run_participants` belum ada.
    for (final code in ['PGRST205', 'PGRST200', '42P01', '42703', 'PGRST202']) {
      expect(
        isMissingSchemaError(PostgrestException(message: 'x', code: code)),
        isTrue,
        reason: code,
      );
    }
    expect(
      isMissingSchemaError(
        const PostgrestException(message: 'x', code: '42501'),
      ),
      isFalse,
    );
    expect(isMissingSchemaError(Exception('lain')), isFalse);
  });
}
