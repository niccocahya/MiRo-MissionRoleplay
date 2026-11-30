-- MiRO v2: semua migrasi untuk PRODUKSI (dibuat oleh tool/build_deploy_sql.py)
-- Jalankan SEKALI di Supabase > SQL Editor proyek produksi.
-- Satu transaksi: jika ada yang gagal, tidak ada yang berubah.

begin;


-- ============================================================
-- 0016_v2_chest_counts_legacy.sql
-- ============================================================
-- 0016 · Peti harian mengakui misi dan foto dari jalur lama
--
-- Masalah (uji HP 30 Nov): open_daily_chest hanya membaca mission_runs dan
-- memories. Misi yang tersimpan lewat jalur lama (mission_logs, sebelum
-- 0010 diterapkan) dan foto lama (journals) tidak dihitung, sehingga klien
-- menampilkan tantangan selesai tetapi server menolak membuka peti.
-- Sekarang: sesi hari ini = mission_runs ATAU mission_logs (completed /
-- replayed) anak milik akun; foto hari ini = memories ATAU journals.
-- Aman: hanya mengganti fungsi; tidak mengubah data.

create or replace function public.open_daily_chest()
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  acc uuid := auth.uid();
  today date := (now() at time zone 'Asia/Jakarta')::date;
  freezes integer;
  give_freeze boolean;
  fish_won integer := 0;
  has_session boolean;
  has_photo boolean;
begin
  if acc is null then
    raise exception 'not_authenticated' using errcode = 'P0001';
  end if;
  if exists (select 1 from public.chest_opens where account_id = acc and day = today) then
    raise exception 'chest_already_opened' using errcode = 'P0001';
  end if;

  select exists (
    select 1 from public.mission_runs
     where account_id = acc
       and (completed_at at time zone 'Asia/Jakarta')::date = today
  ) or exists (
    select 1 from public.mission_logs l
      join public.children c on c.id = l.child_id
     where c.parent_id = acc
       and l.status in ('completed', 'replayed')
       and (l.completed_at at time zone 'Asia/Jakarta')::date = today
  ) into has_session;

  select exists (
    select 1 from public.memories
     where account_id = acc
       and (created_at at time zone 'Asia/Jakarta')::date = today
  ) or exists (
    select 1 from public.journals j
      join public.mission_logs l on l.id = j.mission_log_id
      join public.children c on c.id = l.child_id
     where c.parent_id = acc
       and (l.completed_at at time zone 'Asia/Jakarta')::date = today
  ) into has_photo;

  if not has_session or not has_photo then
    raise exception 'quests_not_done' using errcode = 'P0001';
  end if;

  select streak_freezes into freezes from public.parents where id = acc for update;
  give_freeze := coalesce(freezes, 0) < 2 and random() < 0.2;
  if give_freeze then
    update public.parents set streak_freezes = streak_freezes + 1 where id = acc;
  else
    fish_won := 10 + floor(random() * 21)::integer;
    update public.parents set fish = fish + fish_won where id = acc;
  end if;
  insert into public.chest_opens (account_id, day, fish, gave_freeze)
  values (acc, today, fish_won, give_freeze);
  return jsonb_build_object('fish', fish_won, 'freeze', give_freeze);
end;
$$;

revoke all on function public.open_daily_chest() from public;
grant execute on function public.open_daily_chest() to authenticated;

-- Rollback: jalankan ulang definisi di 0011_v2_open_daily_chest.sql.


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
values ('20261130000016', 'v2_chest_counts_legacy')
on conflict (version) do nothing;

commit;

-- Pemulihan data (hanya jika perlu, setelah berkonsultasi):
--   update public.missions_master m set xp_reward = b.xp_reward
--     from backup_v2.missions_master b where b.id = m.id;
-- Kolom/tabel baru aman dibiarkan; lihat bagian Rollback di tiap migrasi.
