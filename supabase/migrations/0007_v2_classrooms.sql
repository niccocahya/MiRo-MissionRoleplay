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
