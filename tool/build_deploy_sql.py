"""Gabungkan migrasi v2 (0001 sampai terakhir) jadi satu file untuk SQL Editor.

Pakai: python -I tool/build_deploy_sql.py            (semua, v2_production.sql)
       python -I tool/build_deploy_sql.py 16         (mulai 0016, update_0016.sql)

Isi file hasil:
1. Satu transaksi (begin ... commit): gagal di satu langkah = tidak ada
   yang berubah.
2. Cadangan tabel yang datanya diubah migrasi (parents oleh 0001,
   missions_master oleh 0002) ke skema `backup_v2`, sebelum migrasi.
3. Migrasi berurutan.
4. Catat migrasi di `supabase_migrations.schema_migrations` agar
   `supabase db push` kelak tidak mengulang.
"""
import io
import os
import re
import sys

start = int(sys.argv[1]) if len(sys.argv) > 1 else 1

root = os.path.join(os.path.dirname(__file__), '..', 'supabase')
mig_dir = os.path.join(root, 'migrations')
files = sorted(f for f in os.listdir(mig_dir)
               if re.match(r'^\d{4}_.*\.sql$', f) and int(f[:4]) >= max(start, 1))

parts = ["""-- MiRO v2: semua migrasi untuk PRODUKSI (dibuat oleh tool/build_deploy_sql.py)
-- Jalankan SEKALI di Supabase > SQL Editor proyek produksi.
-- Satu transaksi: jika ada yang gagal, tidak ada yang berubah.

begin;

"""]
if start <= 1:
    parts.append("""
-- 1. Cadangan data yang akan diubah (pemulihan: lihat bagian bawah file).
create schema if not exists backup_v2;
create table if not exists backup_v2.parents as table public.parents;
create table if not exists backup_v2.missions_master as table public.missions_master;
revoke all on schema backup_v2 from anon, authenticated;
""")
for f in files:
    sql = io.open(os.path.join(mig_dir, f), encoding='utf-8').read()
    parts.append(f'\n-- ============================================================\n-- {f}\n-- ============================================================\n{sql}\n')

# Versi bergaya timestamp seperti migrasi produksi yang sudah ada.
versions = ', '.join(
    f"('202611300000{int(f[:4]):02d}', '{f[5:-4]}')" for f in files)
parts.append(f"""
-- ============================================================
-- Catatan migrasi (agar tidak diulang oleh Supabase CLI)
-- ============================================================
create schema if not exists supabase_migrations;
create table if not exists supabase_migrations.schema_migrations (
  version text primary key,
  statements text[],
  name text
);
insert into supabase_migrations.schema_migrations (version, name)
values {versions}
on conflict (version) do nothing;

commit;

-- Pemulihan data (hanya jika perlu, setelah berkonsultasi):
--   update public.missions_master m set xp_reward = b.xp_reward
--     from backup_v2.missions_master b where b.id = m.id;
-- Kolom/tabel baru aman dibiarkan; lihat bagian Rollback di tiap migrasi.
""")
out_dir = os.path.join(root, 'deploy')
os.makedirs(out_dir, exist_ok=True)
out = os.path.join(out_dir, 'v2_production.sql' if start <= 1 else f'update_{start:04d}.sql')
io.open(out, 'w', encoding='utf-8', newline='\n').write(''.join(parts))
print(out, len(files), 'migrasi')
