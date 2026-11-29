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
