-- STUB skema lama untuk menguji migrasi v2 secara lokal (PGlite).
--
-- INI BUKAN baseline produksi. Kolom direkonstruksi dari kode Flutter
-- (select/insert/filter di lib/), karena skema produksi belum bisa dibaca
-- (lihat docs/PROGRESS.md). Baseline asli harus ditarik dari produksi ke
-- supabase/migrations/0000_baseline.sql sebelum menguji di staging.

-- Stub Supabase -----------------------------------------------------------
create schema if not exists auth;
create table auth.users (id uuid primary key, email text);
create or replace function auth.uid() returns uuid language sql stable as $$
  select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid;
$$;

create schema if not exists storage;
create table storage.buckets (id text primary key, name text, public boolean);
create table storage.objects (
  id uuid primary key default gen_random_uuid(),
  bucket_id text references storage.buckets(id),
  name text
);
create or replace function storage.foldername(name text) returns text[]
language sql immutable as $$ select string_to_array(name, '/'); $$;
alter table storage.objects enable row level security;

create role authenticated nologin;
create role anon nologin;

-- Tabel lama (rekonstruksi dari kode) -------------------------------------
create table public.parents (
  id uuid primary key references auth.users(id),
  full_name text,
  email text,
  language_code text
);

create table public.children (
  id uuid primary key default gen_random_uuid(),
  parent_id uuid not null references public.parents(id) on delete cascade,
  name text not null,
  age integer,
  avatar_url text,
  total_xp integer default 0,
  current_level integer default 1,
  current_streak integer default 0,
  created_at timestamptz default now()
);

create table public.questionnaires (
  child_id uuid primary key references public.children(id) on delete cascade,
  interests jsonb, learning_styles jsonb, parent_goals jsonb, time_preference text,
  created_at timestamptz default now()
);

create table public.roles_master (id text primary key, role_name_id text, role_name_en text);

create table public.missions_master (
  id text primary key,
  role_id text references public.roles_master(id),
  title_id text, title_en text,
  duration text,
  xp_reward integer default 10,
  skills_reward jsonb,
  achievement_reward_id text
);

create table public.mission_logs (
  id uuid primary key default gen_random_uuid(),
  child_id uuid references public.children(id) on delete cascade,
  role_id text, mission_id text, status text,
  earned_xp integer default 0, earned_skills jsonb,
  rating integer, completed_at timestamptz default now()
);

create table public.child_role_progress (
  child_id uuid references public.children(id) on delete cascade,
  role_id text, unlocked_level integer default 1,
  unique (child_id, role_id)
);

create table public.child_stats (
  child_id uuid primary key references public.children(id) on delete cascade,
  cognitive_score integer default 0, empathy_score integer default 0,
  creativity_score integer default 0, literacy_score integer default 0,
  motoric_score integer default 0
);

create table public.achievements_master (id text primary key, title_id text);
create table public.child_achievements (
  child_id uuid references public.children(id) on delete cascade,
  achievement_id text references public.achievements_master(id),
  unlocked_at timestamptz,
  unique (child_id, achievement_id)
);

create table public.journals (
  id uuid primary key default gen_random_uuid(),
  mission_log_id uuid references public.mission_logs(id) on delete cascade,
  image_url text
);

create table public.reflections (
  id uuid primary key default gen_random_uuid(),
  mission_log_id uuid references public.mission_logs(id) on delete cascade,
  parent_feeling integer, child_feeling integer, notes text,
  created_at timestamptz default now()
);

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  parent_id uuid references public.parents(id) on delete cascade,
  child_id uuid, is_read boolean default false,
  created_at timestamptz default now()
);

-- Kebijakan lama yang diasumsikan (pemilik = parent_id = auth.uid()).
alter table public.children enable row level security;
create policy "lama: orang tua melihat anaknya" on public.children
  for select using (parent_id = auth.uid());
alter table public.mission_logs enable row level security;
create policy "lama: orang tua melihat log anaknya" on public.mission_logs
  for select using (exists (select 1 from public.children c
                             where c.id = child_id and c.parent_id = auth.uid()));
