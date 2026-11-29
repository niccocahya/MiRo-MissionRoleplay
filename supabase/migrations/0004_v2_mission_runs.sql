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
