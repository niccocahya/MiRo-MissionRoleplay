-- MiRO v2: semua migrasi untuk PRODUKSI (dibuat oleh tool/build_deploy_sql.py)
-- Jalankan SEKALI di Supabase > SQL Editor proyek produksi.
-- Satu transaksi: jika ada yang gagal, tidak ada yang berubah.

begin;


-- 1. Cadangan data yang akan diubah (pemulihan: lihat bagian bawah file).
create schema if not exists backup_v2;
create table if not exists backup_v2.parents as table public.parents;
create table if not exists backup_v2.missions_master as table public.missions_master;
revoke all on schema backup_v2 from anon, authenticated;

-- ============================================================
-- 0001_v2_parents_columns.sql
-- ============================================================
-- 0001 · Kolom akun v2 di `parents` (DECISIONS §D.3, H1, H11)
--
-- BELUM DITERAPKAN ke database mana pun. Uji dulu di staging (H4).
-- Aman untuk baris lama: semua kolom baru punya default; tidak ada kolom
-- lama yang diubah atau dihapus (CLAUDE.md aturan 7).
-- Rollback: lihat bagian paling bawah.

alter table public.parents
  add column if not exists account_type text not null default 'parent'
    check (account_type in ('parent', 'teacher')),
  add column if not exists plan text not null default 'free'
    check (plan in ('free', 'family')),
  add column if not exists plan_source text,
  add column if not exists daily_goal_minutes integer not null default 15
    check (daily_goal_minutes between 1 and 240),
  add column if not exists fish integer not null default 0
    check (fish >= 0),
  add column if not exists streak_freezes integer not null default 0
    check (streak_freezes between 0 and 2),
  add column if not exists honorific text
    check (honorific is null or char_length(honorific) <= 20),
  add column if not exists onboarding_completed_at timestamptz;

-- H1: semua pengguna uji coba yang sudah ada = paket Keluarga gratis, agar
-- tidak ada anak atau peran yang terkunci.
-- H11: akun lama dianggap sudah selesai onboarding.
update public.parents
   set plan = 'family',
       plan_source = 'legacy',
       onboarding_completed_at = coalesce(onboarding_completed_at, now())
 where plan_source is null;

comment on column public.parents.plan_source is
  'legacy = pengguna uji coba sebelum v2 (DECISIONS H1)';

-- Rollback (hanya jika belum ada data baru yang bergantung):
-- alter table public.parents
--   drop column if exists onboarding_completed_at,
--   drop column if exists honorific,
--   drop column if exists streak_freezes,
--   drop column if exists fish,
--   drop column if exists daily_goal_minutes,
--   drop column if exists plan_source,
--   drop column if exists plan,
--   drop column if exists account_type;


-- ============================================================
-- 0002_v2_missions_columns.sql
-- ============================================================
-- 0002 · Kolom misi v2 di `missions_master` (DECISIONS H2, H7, H8)
--
-- BELUM DITERAPKAN. Uji dulu di staging (H4).
-- Disesuaikan dengan skema produksi (0000_baseline, 29 Nov 2026):
-- - id misi = uuid dan semua `created_at` sama, jadi urutan dibaca dari
--   gambar langkah pertama (`steps_id[0].image_url` = "CHEF/M3_1.PNG" → 3)
--   dan disimpan di kolom baru `sort_order`;
-- - `duration_minutes` SUDAH ADA di produksi (berisi null): hanya diisi 10.
-- Rollback: lihat bawah. Nilai xp_reward lama disimpan di
-- xp_reward_before_v2.

alter table public.missions_master
  add column if not exists sort_order integer,
  add column if not exists is_capstone boolean not null default false,
  add column if not exists xp_reward_before_v2 integer;

-- Urutan dari nomor M{n} di gambar langkah pertama.
update public.missions_master
   set sort_order = nullif(
         substring(coalesce(steps_id -> 0 ->> 'image_url', '') from 'M(\d+)_'),
         '')::integer
 where sort_order is null;

-- H7: durasi kosong → 10 menit.
update public.missions_master
   set duration_minutes = 10
 where duration_minutes is null;

alter table public.missions_master
  alter column duration_minutes set default 10;

-- H8: kolom is_capstone dibuat (default false) tetapi TIDAK diisi otomatis.
-- Produksi hanya punya 3 sampai 4 misi biasa per peran; Misi Puncak baru
-- ditandai saat kontennya ditulis (keputusan Nic 29 Nov 2026, K36).

-- H2: simpan nilai lama (untuk rollback), lalu misi biasa 10 → 20 dan
-- Misi Puncak → 60.
update public.missions_master
   set xp_reward_before_v2 = xp_reward
 where xp_reward_before_v2 is null;

update public.missions_master
   set xp_reward = case
         when is_capstone then 60
         when coalesce(xp_reward, 10) = 10 then 20
         else xp_reward
       end;

-- Rollback (duration_minutes TIDAK dihapus: kolom itu sudah ada sebelum v2):
-- update public.missions_master set xp_reward = xp_reward_before_v2
--  where xp_reward_before_v2 is not null;
-- alter table public.missions_master alter column duration_minutes drop default;
-- alter table public.missions_master
--   drop column if exists xp_reward_before_v2,
--   drop column if exists is_capstone,
--   drop column if exists sort_order;


-- ============================================================
-- 0003_v2_account_members.sql
-- ============================================================
-- 0003 · Anggota akun: pemilik + pendamping (PRD F15, DECISIONS H9)
--
-- BELUM DITERAPKAN. Akun = baris `parents` (parents.id = auth.uid() pemilik).
-- Kebijakan lama tidak disentuh di sini (H9: aditif).

create table if not exists public.account_members (
  account_id uuid not null references public.parents(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('owner', 'companion')),
  created_at timestamptz not null default now(),
  primary key (account_id, user_id)
);

create index if not exists account_members_user_idx
  on public.account_members (user_id);

-- Setiap akun yang sudah ada punya pemiliknya sendiri sebagai anggota.
insert into public.account_members (account_id, user_id, role)
select p.id, p.id, 'owner'
  from public.parents p
  join auth.users u on u.id = p.id
on conflict do nothing;

-- Pemilik otomatis menjadi anggota untuk akun baru.
create or replace function public.add_owner_membership()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.account_members (account_id, user_id, role)
  values (new.id, new.id, 'owner')
  on conflict do nothing;
  return new;
end;
$$;

drop trigger if exists parents_add_owner on public.parents;
create trigger parents_add_owner
  after insert on public.parents
  for each row execute function public.add_owner_membership();

-- Apakah pengguna yang sedang masuk anggota akun [acc]? Dipakai semua
-- kebijakan RLS v2 (SECURITY_PRIVACY §3).
create or replace function public.is_member(acc uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.account_members
     where account_id = acc and user_id = auth.uid()
  );
$$;

create or replace function public.is_owner(acc uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.account_members
     where account_id = acc and user_id = auth.uid() and role = 'owner'
  );
$$;

alter table public.account_members enable row level security;

create policy "anggota melihat sesama anggota" on public.account_members
  for select using (public.is_member(account_id));
create policy "pemilik menambah anggota" on public.account_members
  for insert with check (public.is_owner(account_id));
create policy "pemilik mengubah anggota" on public.account_members
  for update using (public.is_owner(account_id)) with check (public.is_owner(account_id));
create policy "pemilik menghapus pendamping" on public.account_members
  for delete using (public.is_owner(account_id) and role = 'companion');

-- Rollback:
-- drop trigger if exists parents_add_owner on public.parents;
-- drop function if exists public.add_owner_membership();
-- drop function if exists public.is_owner(uuid);
-- drop function if exists public.is_member(uuid);
-- drop table if exists public.account_members;


-- ============================================================
-- 0004_v2_mission_runs.sql
-- ============================================================
-- 0004 · Sesi misi multi-anak (PRD F5, DECISIONS §D.3)
--
-- BELUM DITERAPKAN. `mission_logs` tetap ditulis per anak agar kode lama dan
-- statistik tetap jalan; `run_id` (nullable) menghubungkannya ke sesi.

create table if not exists public.mission_runs (
  -- Dibuat oleh klien (UUID): membuat complete_mission_run idempoten (QA §5).
  id uuid primary key,
  account_id uuid not null references public.parents(id) on delete cascade,
  mission_id uuid not null references public.missions_master(id) on delete restrict,
  classroom_id uuid,
  attendee_count integer check (attendee_count is null or attendee_count between 1 and 60),
  group_count integer check (group_count is null or group_count between 2 and 10),
  photo_count integer not null default 0 check (photo_count between 0 and 3),
  has_reflection boolean not null default false,
  started_at timestamptz,
  completed_at timestamptz not null default now(),
  created_by uuid not null default auth.uid(),
  result jsonb
);

create index if not exists mission_runs_account_idx
  on public.mission_runs (account_id, completed_at desc);

create table if not exists public.mission_run_participants (
  run_id uuid not null references public.mission_runs(id) on delete cascade,
  child_id uuid not null references public.children(id) on delete cascade,
  primary key (run_id, child_id)
);

alter table public.mission_logs
  add column if not exists run_id uuid references public.mission_runs(id) on delete set null;

create index if not exists mission_logs_run_idx on public.mission_logs (run_id);

alter table public.mission_runs enable row level security;
alter table public.mission_run_participants enable row level security;

-- Klien hanya membaca; penulisan lewat RPC complete_mission_run (security
-- definer), jadi tidak ada kebijakan insert/update untuk klien.
create policy "anggota membaca sesi" on public.mission_runs
  for select using (public.is_member(account_id));
create policy "tanpa tulis langsung sesi" on public.mission_runs
  for insert with check (false);
create policy "tanpa ubah sesi" on public.mission_runs
  for update using (false);
create policy "pemilik menghapus sesi" on public.mission_runs
  for delete using (public.is_owner(account_id));

create policy "anggota membaca peserta" on public.mission_run_participants
  for select using (exists (
    select 1 from public.mission_runs r
     where r.id = run_id and public.is_member(r.account_id)));
create policy "tanpa tulis langsung peserta" on public.mission_run_participants
  for insert with check (false);
create policy "tanpa ubah peserta" on public.mission_run_participants
  for update using (false);
create policy "tanpa hapus langsung peserta" on public.mission_run_participants
  for delete using (false);

-- Rollback:
-- alter table public.mission_logs drop column if exists run_id;
-- drop table if exists public.mission_run_participants;
-- drop table if exists public.mission_runs;


-- ============================================================
-- 0005_v2_memories.sql
-- ============================================================
-- 0005 · Memori foto dan bucket privat (PRD F6, DECISIONS H3, SECURITY §4)
--
-- BELUM DITERAPKAN. Foto baru masuk bucket PRIVAT `memories` dengan path
-- `{account_id}/{uuid}.jpg` (tanpa nama anak). Foto lama di bucket publik
-- `mission-assets` disalin oleh skrip terpisah (H3), TIDAK dihapus di sini;
-- penghapusan per path dari `journals` baru di Fase 9 setelah verifikasi.
-- DILARANG hapus massal dari `mission-assets` (berisi artwork misi).

create table if not exists public.memories (
  id uuid primary key default gen_random_uuid(),
  account_id uuid not null references public.parents(id) on delete cascade,
  run_id uuid references public.mission_runs(id) on delete set null,
  storage_path text not null check (position('..' in storage_path) = 0),
  -- Diisi untuk foto yang disalin dari jurnal lama (H3), agar tidak dobel.
  legacy_journal_id text unique,
  created_at timestamptz not null default now()
);

create index if not exists memories_account_idx
  on public.memories (account_id, created_at desc);

alter table public.memories enable row level security;

create policy "anggota membaca memori" on public.memories
  for select using (public.is_member(account_id));
create policy "anggota menambah memori" on public.memories
  for insert with check (public.is_member(account_id));
create policy "anggota mengubah memori" on public.memories
  for update using (public.is_member(account_id))
  with check (public.is_member(account_id));
create policy "pemilik menghapus memori" on public.memories
  for delete using (public.is_owner(account_id));

-- Bucket privat (signed URL maksimal 1 jam dibuat dari aplikasi).
insert into storage.buckets (id, name, public)
values ('memories', 'memories', false)
on conflict (id) do update set public = false;

-- Folder pertama path = account_id; hanya anggota akun itu.
create policy "anggota membaca foto memori" on storage.objects
  for select using (
    bucket_id = 'memories'
    and public.is_member(((storage.foldername(name))[1])::uuid));
create policy "anggota mengunggah foto memori" on storage.objects
  for insert with check (
    bucket_id = 'memories'
    and public.is_member(((storage.foldername(name))[1])::uuid));
create policy "pemilik menghapus foto memori" on storage.objects
  for delete using (
    bucket_id = 'memories'
    and public.is_owner(((storage.foldername(name))[1])::uuid));

-- Rollback (bucket hanya bisa dihapus setelah kosong):
-- drop policy if exists "pemilik menghapus foto memori" on storage.objects;
-- drop policy if exists "anggota mengunggah foto memori" on storage.objects;
-- drop policy if exists "anggota membaca foto memori" on storage.objects;
-- drop table if exists public.memories;


-- ============================================================
-- 0006_v2_invites.sql
-- ============================================================
-- 0006 · Undangan pendamping (PRD F15, layar 41, SECURITY §5)
--
-- BELUM DITERAPKAN. Kode 6 karakter tanpa O/0/I/1, dibuat di server dengan
-- generator acak kriptografis, berlaku 48 jam, sekali pakai, bisa dicabut.
-- Kode kelas guru TIDAK ada di v2 (DECISIONS C3).

create extension if not exists pgcrypto;

create table if not exists public.invites (
  code text primary key check (code ~ '^[A-HJ-NP-Z2-9]{6}$'),
  account_id uuid not null references public.parents(id) on delete cascade,
  created_by uuid not null default auth.uid(),
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default now() + interval '48 hours',
  used_by uuid references auth.users(id) on delete set null,
  used_at timestamptz,
  revoked_at timestamptz
);

create table if not exists public.invite_attempts (
  user_id uuid not null,
  attempted_at timestamptz not null default now()
);
create index if not exists invite_attempts_user_idx
  on public.invite_attempts (user_id, attempted_at desc);

alter table public.invites enable row level security;
alter table public.invite_attempts enable row level security;

create policy "pemilik melihat undangan" on public.invites
  for select using (public.is_owner(account_id));
create policy "tanpa buat langsung undangan" on public.invites
  for insert with check (false);
create policy "pemilik mencabut undangan" on public.invites
  for update using (public.is_owner(account_id))
  with check (public.is_owner(account_id));
create policy "pemilik menghapus undangan" on public.invites
  for delete using (public.is_owner(account_id));
create policy "tanpa akses percobaan" on public.invite_attempts
  for select using (false);

-- Buat kode (pemilik saja; pendamping maksimal 1 di Gratis, 3 di Keluarga).
create or replace function public.create_invite()
returns text language plpgsql security definer set search_path = public as $$
declare
  acc uuid := auth.uid();
  alphabet constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  new_code text;
  companions integer;
  max_companions integer;
begin
  if not public.is_owner(acc) then
    raise exception 'not_owner' using errcode = '42501';
  end if;
  select count(*) into companions from public.account_members
   where account_id = acc and role = 'companion';
  select case when plan = 'family' then 3 else 1 end into max_companions
    from public.parents where id = acc;
  if companions >= coalesce(max_companions, 1) then
    raise exception 'companion_limit' using errcode = 'P0001';
  end if;
  loop
    select string_agg(substr(alphabet, 1 + (get_byte(r.b, i) % 32), 1), '' order by i)
      into new_code
      from (select gen_random_bytes(6) as b) r, generate_series(0, 5) as i;
    begin
      insert into public.invites (code, account_id) values (new_code, acc);
      return new_code;
    exception when unique_violation then
      null; -- Bentrok kode (sangat jarang): coba lagi.
    end;
  end loop;
end;
$$;

-- Tukar kode (pendamping). Maksimal 5 percobaan salah per 15 menit.
create or replace function public.redeem_invite(p_code text)
returns uuid language plpgsql security definer set search_path = public as $$
declare
  inv public.invites%rowtype;
begin
  if (select count(*) from public.invite_attempts
       where user_id = auth.uid()
         and attempted_at > now() - interval '15 minutes') >= 5 then
    raise exception 'too_many_attempts' using errcode = 'P0001';
  end if;
  select * into inv from public.invites
   where code = upper(p_code) and used_at is null and revoked_at is null
     and expires_at > now()
   for update;
  if not found then
    insert into public.invite_attempts (user_id) values (auth.uid());
    raise exception 'invalid_code' using errcode = 'P0002';
  end if;
  insert into public.account_members (account_id, user_id, role)
  values (inv.account_id, auth.uid(), 'companion')
  on conflict do nothing;
  update public.invites set used_by = auth.uid(), used_at = now()
   where code = inv.code;
  return inv.account_id;
end;
$$;

-- Rollback:
-- drop function if exists public.redeem_invite(text);
-- drop function if exists public.create_invite();
-- drop table if exists public.invite_attempts;
-- drop table if exists public.invites;


-- ============================================================
-- 0007_v2_classrooms.sql
-- ============================================================
-- 0007 · Kelas guru, tanpa data siswa (PRD F3, §7; SECURITY §1.2)
--
-- BELUM DITERAPKAN. Tidak ada kolom nama siswa di mana pun.
-- Sesi kelas = baris `mission_runs` dengan `classroom_id` (satu sumber
-- kebenaran untuk sesi; konsep `class_sessions` di DECISIONS §D.3 dipetakan
-- ke sini, lihat docs/PROGRESS.md "Pemetaan konsep").

create table if not exists public.classrooms (
  id uuid primary key default gen_random_uuid(),
  account_id uuid not null references public.parents(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 30),
  age_range text not null check (age_range in ('3-4', '4-5', '5-6', '6-7', '7-8')),
  est_students integer not null check (est_students between 1 and 60),
  color_index integer not null default 0 check (color_index between 0 and 5),
  total_xp integer not null default 0 check (total_xp >= 0),
  archived_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists classrooms_account_idx on public.classrooms (account_id);

alter table public.mission_runs
  drop constraint if exists mission_runs_classroom_fk;
alter table public.mission_runs
  add constraint mission_runs_classroom_fk
  foreign key (classroom_id) references public.classrooms(id) on delete cascade;

alter table public.classrooms enable row level security;

create policy "anggota membaca kelas" on public.classrooms
  for select using (public.is_member(account_id));
create policy "pemilik menambah kelas" on public.classrooms
  for insert with check (
    public.is_owner(account_id)
    and (select count(*) from public.classrooms c
          where c.account_id = classrooms.account_id
            and c.archived_at is null) < 10);
create policy "pemilik mengubah kelas" on public.classrooms
  for update using (public.is_owner(account_id))
  with check (public.is_owner(account_id));
create policy "pemilik menghapus kelas" on public.classrooms
  for delete using (public.is_owner(account_id));

-- Rollback:
-- alter table public.mission_runs drop constraint if exists mission_runs_classroom_fk;
-- drop table if exists public.classrooms;


-- ============================================================
-- 0008_v2_quests_streak_consents.sql
-- ============================================================
-- 0008 · Tantangan harian, peti, event streak, persetujuan (PRD F9, F10, F16)
--
-- BELUM DITERAPKAN. Tulisan ke tabel permainan (ikan, pembeku, peti) hanya
-- lewat RPC security definer; klien tidak bisa menulis langsung
-- (SECURITY §3: saldo dicek dalam transaksi).

create table if not exists public.daily_quests (
  account_id uuid not null references public.parents(id) on delete cascade,
  day date not null,
  quest_kind text not null,
  progress integer not null default 0 check (progress >= 0),
  claimed boolean not null default false,
  primary key (account_id, day, quest_kind)
);

create table if not exists public.chest_opens (
  account_id uuid not null references public.parents(id) on delete cascade,
  day date not null,
  fish integer not null default 0 check (fish >= 0),
  gave_freeze boolean not null default false,
  opened_at timestamptz not null default now(),
  primary key (account_id, day)
);

-- Pembeku dipakai dan pemulihan streak dengan ikan (DECISIONS B5).
create table if not exists public.streak_events (
  account_id uuid not null references public.parents(id) on delete cascade,
  day date not null,
  kind text not null check (kind in ('freeze', 'restore')),
  created_at timestamptz not null default now(),
  primary key (account_id, day)
);

create table if not exists public.consents (
  id uuid primary key default gen_random_uuid(),
  account_id uuid not null references public.parents(id) on delete cascade,
  policy_version text not null,
  photos boolean not null default true,
  email_reports boolean not null default false,
  agreed_at timestamptz not null default now()
);

alter table public.daily_quests enable row level security;
alter table public.chest_opens enable row level security;
alter table public.streak_events enable row level security;
alter table public.consents enable row level security;

create policy "anggota membaca tantangan" on public.daily_quests
  for select using (public.is_member(account_id));
create policy "tanpa tulis langsung tantangan" on public.daily_quests
  for insert with check (false);
create policy "tanpa ubah langsung tantangan" on public.daily_quests
  for update using (false);
create policy "tanpa hapus tantangan" on public.daily_quests
  for delete using (false);

create policy "anggota membaca peti" on public.chest_opens
  for select using (public.is_member(account_id));
create policy "tanpa tulis langsung peti" on public.chest_opens
  for insert with check (false);
create policy "tanpa ubah peti" on public.chest_opens
  for update using (false);
create policy "tanpa hapus peti" on public.chest_opens
  for delete using (false);

create policy "anggota membaca event streak" on public.streak_events
  for select using (public.is_member(account_id));
create policy "tanpa tulis langsung event streak" on public.streak_events
  for insert with check (false);
create policy "tanpa ubah event streak" on public.streak_events
  for update using (false);
create policy "tanpa hapus event streak" on public.streak_events
  for delete using (false);

create policy "anggota membaca persetujuan" on public.consents
  for select using (public.is_member(account_id));
create policy "pemilik mencatat persetujuan" on public.consents
  for insert with check (public.is_owner(account_id));
create policy "persetujuan tidak diubah" on public.consents
  for update using (false);
create policy "pemilik menghapus persetujuan" on public.consents
  for delete using (public.is_owner(account_id));

-- Pakai pembeku untuk hari-hari terlewat (dipanggil saat app dibuka; hari
-- dihitung di klien dengan freezesToApply, dicek ulang di sini).
create or replace function public.apply_streak_freezes(p_days date[])
returns integer language plpgsql security definer set search_path = public as $$
declare
  acc uuid := auth.uid();
  owned integer;
  n integer := coalesce(array_length(p_days, 1), 0);
begin
  if n = 0 then return 0; end if;
  select streak_freezes into owned from public.parents where id = acc for update;
  if owned is null or owned < n then
    raise exception 'not_enough_freezes' using errcode = 'P0001';
  end if;
  insert into public.streak_events (account_id, day, kind)
  select acc, d, 'freeze' from unnest(p_days) as d
  on conflict do nothing;
  update public.parents set streak_freezes = streak_freezes - n where id = acc;
  return n;
end;
$$;

-- Pulihkan streak dengan 200 ikan (hanya hari setelah putus, PRD F9).
create or replace function public.restore_streak(p_day date)
returns void language plpgsql security definer set search_path = public as $$
declare
  acc uuid := auth.uid();
  today date := (now() at time zone 'Asia/Jakarta')::date;
begin
  if p_day <> today - 1 then
    raise exception 'restore_window_passed' using errcode = 'P0001';
  end if;
  update public.parents set fish = fish - 200 where id = acc and fish >= 200;
  if not found then
    raise exception 'not_enough_fish' using errcode = 'P0001';
  end if;
  insert into public.streak_events (account_id, day, kind)
  values (acc, p_day, 'restore');
end;
$$;

-- Beli pembeku (100 ikan, maksimal 2 disimpan).
create or replace function public.buy_streak_freeze()
returns void language plpgsql security definer set search_path = public as $$
begin
  update public.parents
     set fish = fish - 100, streak_freezes = streak_freezes + 1
   where id = auth.uid() and fish >= 100 and streak_freezes < 2;
  if not found then
    raise exception 'cannot_buy_freeze' using errcode = 'P0001';
  end if;
end;
$$;

-- Rollback:
-- drop function if exists public.buy_streak_freeze();
-- drop function if exists public.restore_streak(date);
-- drop function if exists public.apply_streak_freezes(date[]);
-- drop table if exists public.consents;
-- drop table if exists public.streak_events;
-- drop table if exists public.chest_opens;
-- drop table if exists public.daily_quests;


-- ============================================================
-- 0009_v2_rls_additive_legacy.sql
-- ============================================================
-- 0009 · Kebijakan RLS aditif untuk tabel lama (DECISIONS H9, PRD F15)
--
-- BELUM DITERAPKAN. Menambah kebijakan berbasis `is_member()` DI SAMPING
-- kebijakan lama (Postgres menggabungkan kebijakan permissive dengan OR),
-- supaya pendamping bisa membaca dan menulis data anak akun yang sama.
-- Kebijakan lama TIDAK dicabut di sini. Pencabutan ada di file terpisah
-- (0099, tidak dijalankan) dan hanya setelah tes lintas akun lulus di
-- staging.
--
-- Migrasi ini juga TIDAK mengubah status RLS tabel. Jika baseline staging
-- menunjukkan tabel lama tanpa RLS, itu temuan keamanan terpisah yang harus
-- diputuskan Nic (lihat docs/PROGRESS.md).
--
-- Pendamping TIDAK bisa menghapus anak (PRD F15): hapus anak hanya pemilik.

-- Akun pemilik seorang anak.
create or replace function public.child_account(p_child uuid)
returns uuid language sql stable security definer set search_path = public as $$
  select parent_id from public.children where id = p_child;
$$;

-- children ---------------------------------------------------------------
create policy "v2 anggota membaca anak" on public.children
  for select using (public.is_member(parent_id));
create policy "v2 anggota menambah anak" on public.children
  for insert with check (public.is_member(parent_id));
create policy "v2 anggota mengubah anak" on public.children
  for update using (public.is_member(parent_id))
  with check (public.is_member(parent_id));
create policy "v2 pemilik menghapus anak" on public.children
  for delete using (public.is_owner(parent_id));

-- Tabel per anak (child_id) ----------------------------------------------
do $$
declare
  t text;
begin
  foreach t in array array[
    'questionnaires', 'child_stats', 'child_role_progress',
    'mission_logs', 'child_achievements'
  ] loop
    execute format(
      'create policy "v2 anggota membaca %1$s" on public.%1$I
         for select using (public.is_member(public.child_account(child_id)))', t);
    execute format(
      'create policy "v2 anggota menambah %1$s" on public.%1$I
         for insert with check (public.is_member(public.child_account(child_id)))', t);
    execute format(
      'create policy "v2 anggota mengubah %1$s" on public.%1$I
         for update using (public.is_member(public.child_account(child_id)))
         with check (public.is_member(public.child_account(child_id)))', t);
    execute format(
      'create policy "v2 pemilik menghapus %1$s" on public.%1$I
         for delete using (public.is_owner(public.child_account(child_id)))', t);
  end loop;
end $$;

-- journals dan reflections lewat mission_logs -------------------------------
create or replace function public.log_account(p_log uuid)
returns uuid language sql stable security definer set search_path = public as $$
  select c.parent_id from public.mission_logs l
    join public.children c on c.id = l.child_id
   where l.id = p_log;
$$;

do $$
declare
  t text;
begin
  foreach t in array array['journals', 'reflections'] loop
    execute format(
      'create policy "v2 anggota membaca %1$s" on public.%1$I
         for select using (public.is_member(public.log_account(mission_log_id)))', t);
    execute format(
      'create policy "v2 anggota menambah %1$s" on public.%1$I
         for insert with check (public.is_member(public.log_account(mission_log_id)))', t);
    execute format(
      'create policy "v2 anggota mengubah %1$s" on public.%1$I
         for update using (public.is_member(public.log_account(mission_log_id)))
         with check (public.is_member(public.log_account(mission_log_id)))', t);
    execute format(
      'create policy "v2 pemilik menghapus %1$s" on public.%1$I
         for delete using (public.is_owner(public.log_account(mission_log_id)))', t);
  end loop;
end $$;

-- notifications (per akun) ----------------------------------------------
create policy "v2 anggota membaca notifikasi" on public.notifications
  for select using (public.is_member(parent_id));
create policy "v2 anggota menandai notifikasi" on public.notifications
  for update using (public.is_member(parent_id))
  with check (public.is_member(parent_id));

-- Rollback: hapus semua kebijakan berawalan "v2 " pada tabel di atas dan
-- fungsi child_account / log_account. Contoh:
-- drop policy if exists "v2 anggota membaca anak" on public.children;
-- drop function if exists public.log_account(uuid);
-- drop function if exists public.child_account(uuid);


-- ============================================================
-- 0010_v2_complete_mission_run.sql
-- ============================================================
-- 0010 · RPC complete_mission_run (DECISIONS §D.4, H2, H10; QA §5)
--
-- BELUM DITERAPKAN. Satu transaksi atomik menggantikan 5 tulisan terpisah
-- dari klien (mission_journal_screen.dart). Aturan HARUS identik dengan
-- lib/core/game/mission_run.dart + xp.dart; diuji di
-- supabase/tests/run_tests.mjs dengan kasus yang sama dengan
-- test/data/repositories_test.dart.
--
-- Idempoten: p_run_id dibuat klien. Panggilan kedua dengan run_id yang sama
-- mengembalikan hasil yang tersimpan tanpa menulis apa pun.
--
-- `mission_logs` tetap ditulis per anak (dengan run_id), dan bonus XP
-- masuk ke `earned_xp` baris yang sama (H2), sehingga
-- `progress_repair_service` (jumlah earned_xp) tetap benar.

-- Kolom child_stats untuk sebuah kunci skill (sama dengan skillStatColumn
-- di lib/core/constants/skills.dart, termasuk alias bahasa Indonesia).
create or replace function public.skill_stat_column(p_key text)
returns text language sql immutable as $$
  select case lower(trim(p_key))
    when 'kognitif' then 'cognitive_score'
    when 'empati' then 'empathy_score'
    when 'kreativitas' then 'creativity_score'
    when 'literasi' then 'literacy_score'
    when 'motorik' then 'motoric_score'
    else lower(trim(p_key)) || '_score'
  end;
$$;

create or replace function public.complete_mission_run(
  p_run_id uuid,
  p_mission_id text,
  p_child_ids uuid[],
  p_started_at timestamptz,
  p_completed_at timestamptz,
  p_photo_count integer default 0,
  p_has_reflection boolean default false
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  acc uuid;
  existing jsonb;
  m record;
  base_xp integer;
  child uuid;
  already boolean;
  played boolean;
  xp integer;
  skills jsonb;
  skill record;
  col text;
  results jsonb := '[]'::jsonb;
  run_day date := (p_completed_at at time zone 'Asia/Jakarta')::date;
begin
  if p_child_ids is null or array_length(p_child_ids, 1) is null then
    raise exception 'no_participants' using errcode = '22023';
  end if;
  if p_photo_count < 0 or p_photo_count > 3 then
    raise exception 'invalid_photo_count' using errcode = '22023';
  end if;

  -- Semua anak harus milik satu akun, dan pemanggil harus anggotanya.
  select min(c.parent_id::text)::uuid into acc
    from public.children c where c.id = any(p_child_ids);
  if acc is null
     or (select count(distinct c.parent_id) from public.children c
          where c.id = any(p_child_ids)) <> 1
     or (select count(*) from public.children c
          where c.id = any(p_child_ids)) <> array_length(p_child_ids, 1)
     or not public.is_member(acc) then
    raise exception 'forbidden' using errcode = '42501';
  end if;

  -- Idempoten.
  select r.result into existing from public.mission_runs r where r.id = p_run_id;
  if found then
    return existing;
  end if;

  -- Produksi: missions_master.id = uuid (0000_baseline); mission_logs dan
  -- mission_runs menyimpan uuid yang sama.
  select mm.id as id, mm.role_id::text as role_id, mm.xp_reward,
         mm.is_capstone, coalesce(mm.skills_reward, '{}'::jsonb) as skills_reward,
         mm.achievement_reward_id::text as achievement_reward_id
    into m
    from public.missions_master mm where mm.id::text = p_mission_id;
  if not found then
    raise exception 'mission_not_found' using errcode = 'P0002';
  end if;

  -- xp.dart: nilai kosong/≤0 memakai default (Puncak 60, biasa 20).
  base_xp := case
    when m.xp_reward is null or m.xp_reward <= 0 then
      case when m.is_capstone then 60 else 20 end
    else m.xp_reward
  end;

  insert into public.mission_runs (
    id, account_id, mission_id, photo_count, has_reflection,
    started_at, completed_at, created_by)
  values (
    p_run_id, acc, m.id, p_photo_count, p_has_reflection,
    p_started_at, p_completed_at, auth.uid());

  foreach child in array p_child_ids loop
    insert into public.mission_run_participants (run_id, child_id)
    values (p_run_id, child);

    already := exists (
      select 1 from public.mission_logs l
       where l.child_id = child and l.mission_id::text = p_mission_id
         and l.status = 'completed');
    played := exists (
      select 1 from public.mission_logs l
       where l.child_id = child and l.status = 'completed'
         and (l.completed_at at time zone 'Asia/Jakarta')::date = run_day);

    if already then
      xp := 0;
      skills := '{}'::jsonb;
    else
      xp := base_xp
        + case when p_photo_count > 0 then 5 else 0 end
        + case when p_has_reflection then 5 else 0 end
        + case when played then 0 else 5 end;
      -- Hanya poin positif (mission_run.dart: e.value > 0). Data lama bisa
      -- menyimpan angka sebagai teks ("3"); dibaca seperti readIntMap di
      -- Dart dan disimpan sebagai angka bulat.
      select coalesce(jsonb_object_agg(key, pts), '{}'::jsonb) into skills
        from (
          select key,
                 round(case jsonb_typeof(value)
                   when 'number' then (value)::text::numeric
                   when 'string' then nullif(
                     substring(value #>> '{}' from '-?\d+(?:\.\d+)?'), '')::numeric
                 end)::integer as pts
            from jsonb_each(m.skills_reward)
        ) s
       where pts > 0;
    end if;

    insert into public.mission_logs (
      child_id, role_id, mission_id, status, earned_xp, earned_skills,
      completed_at, run_id)
    values (
      child, m.role_id, m.id,
      case when already then 'replayed' else 'completed' end,
      xp, skills, p_completed_at, p_run_id);

    if not already then
      update public.children set total_xp = coalesce(total_xp, 0) + xp
       where id = child;

      insert into public.child_role_progress (child_id, role_id, unlocked_level)
      values (child, m.role_id, 2)
      on conflict (child_id, role_id)
      do update set unlocked_level = coalesce(child_role_progress.unlocked_level, 1) + 1;

      insert into public.child_stats (child_id) values (child)
      on conflict (child_id) do nothing;
      for skill in select key, (value)::text::integer as pts from jsonb_each(skills) loop
        col := public.skill_stat_column(skill.key);
        execute format(
          'update public.child_stats set %1$I = coalesce(%1$I, 0) + $1 where child_id = $2',
          col)
        using skill.pts, child;
      end loop;

      if m.achievement_reward_id is not null then
        insert into public.child_achievements (child_id, achievement_id, unlocked_at)
        values (child, m.achievement_reward_id, p_completed_at)
        on conflict do nothing;
      end if;
    end if;

    results := results || jsonb_build_object(
      'child_id', child, 'xp', xp, 'replay', already, 'skills', skills);
  end loop;

  existing := jsonb_build_object('run_id', p_run_id, 'participants', results);
  update public.mission_runs set result = existing where id = p_run_id;
  return existing;
end;
$$;

revoke all on function public.complete_mission_run(uuid, text, uuid[], timestamptz, timestamptz, integer, boolean) from public;
grant execute on function public.complete_mission_run(uuid, text, uuid[], timestamptz, timestamptz, integer, boolean) to authenticated;

-- Rollback:
-- drop function if exists public.complete_mission_run(uuid, text, uuid[], timestamptz, timestamptz, integer, boolean);
-- drop function if exists public.skill_stat_column(text);


-- ============================================================
-- 0011_v2_open_daily_chest.sql
-- ============================================================
-- 0011 v2: buka peti harian (layar 10, PRD F10).
--
-- Klien tidak boleh menulis chest_opens/parents.fish langsung (0008).
-- Server memeriksa: peti hari ini belum dibuka, ada sesi misi selesai hari
-- ini, dan ada foto momen hari ini (dua tantangan tetap). Tantangan ketiga
-- bervariasi per akun dan hanya diperiksa di klien.
-- Hadiah: 10 sampai 30 ikan, atau 1 Pembeku Streak (peluang 1/5, hanya
-- jika simpanan < 2). Aman untuk data lama: hanya menambah fungsi.

create or replace function public.open_daily_chest()
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  acc uuid := auth.uid();
  today date := (now() at time zone 'Asia/Jakarta')::date;
  freezes integer;
  give_freeze boolean;
  fish_won integer := 0;
begin
  if acc is null then
    raise exception 'not_authenticated' using errcode = 'P0001';
  end if;
  if exists (select 1 from public.chest_opens where account_id = acc and day = today) then
    raise exception 'chest_already_opened' using errcode = 'P0001';
  end if;
  if not exists (
    select 1 from public.mission_runs
     where account_id = acc
       and (completed_at at time zone 'Asia/Jakarta')::date = today
  ) or not exists (
    select 1 from public.memories
     where account_id = acc
       and (created_at at time zone 'Asia/Jakarta')::date = today
  ) then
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

-- Rollback:
-- drop function if exists public.open_daily_chest();


-- ============================================================
-- 0012_v2_child_avatar_color.sql
-- ============================================================
-- 0012 v2: warna avatar anak (layar 16, 39). Kolom baru nullable, aman
-- untuk baris lama (null = warna dari id, sama seperti sekarang).

alter table public.children
  add column if not exists avatar_color smallint
    check (avatar_color is null or avatar_color between 0 and 5);

-- Rollback:
-- alter table public.children drop column if exists avatar_color;


-- ============================================================
-- 0013_v2_account_members_view.sql
-- ============================================================
-- 0013 v2: daftar anggota akun dengan nama (Undang pendamping 41).
-- `parents` hanya bisa dibaca pemiliknya (RLS lama), jadi nama pendamping
-- diambil lewat fungsi security definer yang hanya mengembalikan anggota
-- akun tempat pemanggil juga menjadi anggota. Tanpa email.

create or replace function public.account_members_view(p_account uuid)
returns table (user_id uuid, role text, full_name text, joined_at timestamptz)
language sql stable security definer set search_path = public as $$
  select m.user_id, m.role, p.full_name, m.created_at
    from public.account_members m
    left join public.parents p on p.id = m.user_id
   where m.account_id = p_account
     and public.is_member(p_account)
   order by m.role desc, m.created_at;
$$;

revoke all on function public.account_members_view(uuid) from public;
grant execute on function public.account_members_view(uuid) to authenticated;

-- Rollback:
-- drop function if exists public.account_members_view(uuid);


-- ============================================================
-- 0014_v2_complete_class_run.sql
-- ============================================================
-- 0014 v2: sesi misi di kelas (Guru, layar 13, 51, 05). Tanpa data siswa:
-- hanya jumlah hadir dan jumlah kelompok. XP masuk ke kelas
-- (classrooms.total_xp), bukan ke anak. Idempoten berdasarkan p_run_id.
-- Perasaan guru dari Refleksi disimpan di mission_runs.teacher_feeling.

alter table public.mission_runs
  add column if not exists teacher_feeling smallint
    check (teacher_feeling is null or teacher_feeling between 1 and 5);

create or replace function public.complete_class_run(
  p_run_id uuid,
  p_classroom_id uuid,
  p_mission_id text,
  p_started_at timestamptz,
  p_completed_at timestamptz,
  p_attendees integer,
  p_groups integer,
  p_photo_count integer,
  p_has_reflection boolean,
  p_teacher_feeling smallint default null
)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  acc uuid;
  m record;
  existing jsonb;
  xp integer;
  before_xp integer;
begin
  select c.account_id, c.total_xp into acc, before_xp
    from public.classrooms c
   where c.id = p_classroom_id and c.archived_at is null;
  if acc is null or not public.is_member(acc) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if p_attendees is null or p_attendees < 1 or p_attendees > 60 then
    raise exception 'invalid_attendees' using errcode = '22023';
  end if;
  if p_groups is not null and (p_groups < 2 or p_groups > 10) then
    raise exception 'invalid_groups' using errcode = '22023';
  end if;
  if p_photo_count < 0 or p_photo_count > 3 then
    raise exception 'invalid_photo_count' using errcode = '22023';
  end if;

  select r.result into existing from public.mission_runs r where r.id = p_run_id;
  if found then
    return existing;
  end if;

  select mm.id, mm.xp_reward, coalesce(mm.is_capstone, false) as is_capstone
    into m from public.missions_master mm where mm.id::text = p_mission_id;
  if not found then
    raise exception 'mission_not_found' using errcode = 'P0002';
  end if;

  xp := case when coalesce(m.xp_reward, 0) <= 0
             then case when m.is_capstone then 60 else 20 end
             else m.xp_reward end
        + case when p_photo_count > 0 then 5 else 0 end
        + case when p_has_reflection then 5 else 0 end;

  insert into public.mission_runs (
    id, account_id, mission_id, classroom_id, attendee_count, group_count,
    photo_count, has_reflection, started_at, completed_at, created_by,
    teacher_feeling)
  values (
    p_run_id, acc, m.id, p_classroom_id, p_attendees, p_groups,
    p_photo_count, p_has_reflection, p_started_at, p_completed_at, auth.uid(),
    p_teacher_feeling);

  update public.classrooms set total_xp = total_xp + xp
   where id = p_classroom_id;

  existing := jsonb_build_object(
    'run_id', p_run_id, 'xp', xp,
    'total_xp_before', before_xp, 'total_xp_after', before_xp + xp);
  update public.mission_runs set result = existing where id = p_run_id;
  return existing;
end;
$$;

revoke all on function public.complete_class_run(uuid, uuid, text, timestamptz, timestamptz, integer, integer, integer, boolean, smallint) from public;
grant execute on function public.complete_class_run(uuid, uuid, text, timestamptz, timestamptz, integer, integer, integer, boolean, smallint) to authenticated;

-- Rollback:
-- drop function if exists public.complete_class_run(uuid, uuid, text, timestamptz, timestamptz, integer, integer, integer, boolean, smallint);
-- alter table public.mission_runs drop column if exists teacher_feeling;


-- ============================================================
-- 0015_v2_subscriptions.sql
-- ============================================================
-- 0015 · Langganan Paket Keluarga (Fase 8, PRD §8)
--
-- BELUM DITERAPKAN ke database mana pun. Uji dulu di staging (H4).
-- Aman untuk baris lama: kolom baru nullable, tabel baru, trigger baru.
-- Pengguna lama (`plan_source = 'legacy'`, H1) tidak tersentuh.
--
-- Prinsip: status paket HANYA diubah server (Edge Function `verify-purchase`
-- dengan service role). Klien boleh membaca, tidak boleh menulis.
-- Rollback: lihat bagian paling bawah.

alter table public.parents
  add column if not exists plan_expires_at timestamptz,
  add column if not exists trial_ends_at timestamptz;

comment on column public.parents.plan_expires_at is
  'Akhir periode langganan toko; null = tanpa batas (legacy). Ditulis server.';

-- Catatan pembelian dari toko (satu baris per langganan toko).
create table if not exists public.subscriptions (
  id uuid primary key default gen_random_uuid(),
  parent_id uuid not null references public.parents (id) on delete cascade,
  platform text not null check (platform in ('android', 'ios')),
  product_id text not null,
  -- Token pembelian Google / original_transaction_id Apple. Unik: satu
  -- pembelian tidak bisa dipakai dua akun.
  store_ref text not null unique,
  status text not null
    check (status in ('trial', 'active', 'grace', 'canceled', 'expired', 'pending')),
  trial_ends_at timestamptz,
  expires_at timestamptz,
  auto_renew boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists subscriptions_parent_idx
  on public.subscriptions (parent_id);

alter table public.subscriptions enable row level security;

do $$
begin
  if not exists (select 1 from pg_policies where schemaname = 'public'
                  and tablename = 'subscriptions'
                  and policyname = 'Parents read own subscriptions') then
    create policy "Parents read own subscriptions" on public.subscriptions
      for select to authenticated using (parent_id = auth.uid());
  end if;
end $$;
-- Tidak ada policy insert/update/delete: hanya service role.

-- Kolom paket di `parents` dikunci untuk klien. Fungsi SECURITY DEFINER dan
-- service role berjalan sebagai role lain, jadi tetap boleh menulis.
create or replace function public.guard_parent_plan()
returns trigger
language plpgsql
as $$
begin
  if current_user not in ('authenticated', 'anon') then
    return new;
  end if;
  if tg_op = 'INSERT' then
    -- Akun baru selalu mulai Gratis, apa pun yang dikirim klien.
    new.plan := 'free';
    new.plan_source := null;
    new.plan_expires_at := null;
    new.trial_ends_at := null;
    return new;
  end if;
  if new.plan is distinct from old.plan
     or new.plan_source is distinct from old.plan_source
     or new.plan_expires_at is distinct from old.plan_expires_at
     or new.trial_ends_at is distinct from old.trial_ends_at then
    raise exception 'plan_is_server_managed' using errcode = '42501';
  end if;
  return new;
end;
$$;

drop trigger if exists parents_guard_plan on public.parents;
create trigger parents_guard_plan
  before insert or update on public.parents
  for each row execute function public.guard_parent_plan();

-- Rollback:
-- drop trigger if exists parents_guard_plan on public.parents;
-- drop function if exists public.guard_parent_plan();
-- drop table if exists public.subscriptions;
-- alter table public.parents
--   drop column if exists trial_ends_at,
--   drop column if exists plan_expires_at;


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
values ('20261130000001', 'v2_parents_columns'), ('20261130000002', 'v2_missions_columns'), ('20261130000003', 'v2_account_members'), ('20261130000004', 'v2_mission_runs'), ('20261130000005', 'v2_memories'), ('20261130000006', 'v2_invites'), ('20261130000007', 'v2_classrooms'), ('20261130000008', 'v2_quests_streak_consents'), ('20261130000009', 'v2_rls_additive_legacy'), ('20261130000010', 'v2_complete_mission_run'), ('20261130000011', 'v2_open_daily_chest'), ('20261130000012', 'v2_child_avatar_color'), ('20261130000013', 'v2_account_members_view'), ('20261130000014', 'v2_complete_class_run'), ('20261130000015', 'v2_subscriptions'), ('20261130000016', 'v2_chest_counts_legacy')
on conflict (version) do nothing;

commit;

-- Pemulihan data (hanya jika perlu, setelah berkonsultasi):
--   update public.missions_master m set xp_reward = b.xp_reward
--     from backup_v2.missions_master b where b.id = m.id;
-- Kolom/tabel baru aman dibiarkan; lihat bagian Rollback di tiap migrasi.
