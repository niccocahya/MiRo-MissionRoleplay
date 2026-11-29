-- 0000 baseline: skema produksi (project kbfitbaxifwzhonmcsnx) per 29 Nov
-- 2026, dibaca read-only lewat MCP (information_schema, pg_constraint,
-- pg_policies, pg_proc, pg_trigger, pg_indexes). DECISIONS §D1.
--
-- Tujuan: membangun staging kosong dan uji lokal (PGlite) yang sama dengan
-- produksi sebelum migrasi 0001+. Idempoten: di produksi semua perintah di
-- sini tidak mengubah apa pun. Tanpa data (misi, lencana, sertifikat harus
-- disalin terpisah untuk staging).
--
-- Kolom default `extensions.uuid_generate_v4()` di produksi ditulis sebagai
-- `gen_random_uuid()` agar jalan di Postgres tanpa ekstensi uuid-ossp;
-- hasilnya sama (uuid v4).

create table if not exists public.parents (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null unique,
  full_name text,
  is_premium boolean default false,
  premium_until timestamptz,
  created_at timestamptz default now(),
  language_code text default 'en'
);

create table if not exists public.children (
  id uuid primary key default gen_random_uuid(),
  parent_id uuid references public.parents(id) on delete cascade,
  name text not null,
  age integer not null,
  avatar_url text,
  current_level integer default 1,
  total_xp integer default 0,
  current_streak integer default 0,
  last_active_date date,
  created_at timestamptz default now()
);

create table if not exists public.questionnaires (
  id uuid primary key default gen_random_uuid(),
  child_id uuid unique references public.children(id) on delete cascade,
  interests text[],
  learning_styles text[],
  parent_goals text[],
  time_preference text,
  created_at timestamptz default now()
);

create table if not exists public.roles_master (
  id text primary key,
  role_name_id text not null,
  role_name_en text not null
);

create table if not exists public.achievements_master (
  id text primary key,
  role_id text not null references public.roles_master(id) on delete restrict,
  title_id text not null,
  description_id text,
  icon_url text,
  title_en text,
  description_en text
);

create table if not exists public.certifications_master (
  id text primary key,
  role_id text not null references public.roles_master(id) on delete restrict,
  title_id text not null,
  required_achievement_ids text[] not null,
  icon_url text,
  title_en text
);

create table if not exists public.missions_master (
  id uuid primary key default gen_random_uuid(),
  role_id text not null references public.roles_master(id) on delete restrict,
  xp_reward integer default 10,
  duration_minutes integer,
  is_active boolean default true,
  created_at timestamptz not null default timezone('utc', now()),
  title_id text not null default '',
  title_en text not null default '',
  description_id text not null default '',
  description_en text not null default '',
  tools_id jsonb default '[]'::jsonb,
  tools_en jsonb default '[]'::jsonb,
  steps_id jsonb default '[]'::jsonb,
  steps_en jsonb default '[]'::jsonb,
  parent_material_id text,
  parent_material_en text,
  general_tips_id jsonb default '[]'::jsonb,
  general_tips_en jsonb default '[]'::jsonb,
  skills_reward jsonb default '{}'::jsonb,
  achievement_reward_id text references public.achievements_master(id) on delete restrict
);

create table if not exists public.mission_logs (
  id uuid primary key default gen_random_uuid(),
  child_id uuid references public.children(id) on delete cascade,
  role_id text not null references public.roles_master(id) on delete restrict,
  mission_id uuid not null references public.missions_master(id) on delete restrict,
  status text default 'in_progress',
  earned_xp integer default 0,
  earned_skills jsonb,
  completed_at timestamptz,
  rating smallint constraint mission_logs_rating_range
    check (rating is null or (rating >= 1 and rating <= 5))
);

create table if not exists public.child_role_progress (
  child_id uuid not null references public.children(id) on delete cascade,
  role_id text not null references public.roles_master(id) on delete restrict,
  unlocked_level integer default 1,
  primary key (child_id, role_id)
);

create table if not exists public.child_stats (
  child_id uuid primary key references public.children(id) on delete cascade,
  cognitive_score integer default 0,
  empathy_score integer default 0,
  creativity_score integer default 0,
  literacy_score integer default 0,
  motoric_score integer default 0
);

create table if not exists public.child_achievements (
  child_id uuid not null references public.children(id) on delete cascade,
  achievement_id text not null references public.achievements_master(id) on delete restrict,
  unlocked_at timestamptz default now(),
  primary key (child_id, achievement_id)
);

create table if not exists public.child_certifications (
  id uuid primary key default gen_random_uuid(),
  child_id uuid references public.children(id) on delete cascade,
  certification_id text references public.certifications_master(id) on delete restrict,
  issued_at timestamptz default now(),
  certificate_url text,
  unique (child_id, certification_id)
);

create table if not exists public.journals (
  id uuid primary key default gen_random_uuid(),
  mission_log_id uuid references public.mission_logs(id) on delete cascade,
  step_index integer not null,
  image_url text not null,
  created_at timestamptz default now()
);

create table if not exists public.reflections (
  id uuid primary key default gen_random_uuid(),
  mission_log_id uuid references public.mission_logs(id) on delete cascade,
  parent_feeling integer,
  child_feeling integer,
  notes text,
  created_at timestamptz default now()
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  parent_id uuid references public.parents(id) on delete cascade,
  type text not null,
  title_id text not null,
  title_en text not null,
  desc_id text not null,
  desc_en text not null,
  is_read boolean default false,
  created_at timestamptz not null default timezone('utc', now()),
  child_id uuid references public.children(id) on delete set null
);

create table if not exists public.ai_chats (
  id uuid primary key default gen_random_uuid(),
  parent_id uuid references public.parents(id) on delete cascade,
  role text not null,
  message text not null,
  context_tags text,
  created_at timestamptz default now(),
  child_id uuid references public.children(id) on delete set null
);

create table if not exists public.feedback (
  id uuid primary key default gen_random_uuid(),
  parent_id uuid not null references public.parents(id) on delete cascade,
  child_id uuid references public.children(id) on delete set null,
  type text not null check (type = any (array['bug', 'feedback', 'rating'])),
  rating integer check (rating >= 1 and rating <= 5),
  message text not null,
  app_version text,
  created_at timestamptz not null default now()
);

create table if not exists public.transactions (
  order_id text primary key,
  parent_id uuid references public.parents(id) on delete cascade,
  amount numeric not null,
  status text default 'pending',
  checkout_url text,
  metadata jsonb,
  created_at timestamptz default now()
);

-- Indeks --------------------------------------------------------------------
create index if not exists ai_chats_child_id_idx on public.ai_chats (child_id);
create index if not exists idx_achievements_master_role_id on public.achievements_master (role_id);
create index if not exists idx_ai_chats_parent_id on public.ai_chats (parent_id);
create index if not exists idx_certifications_master_role_id on public.certifications_master (role_id);
create index if not exists idx_child_achievements_achievement_id on public.child_achievements (achievement_id);
create index if not exists idx_child_certifications_certification_id on public.child_certifications (certification_id);
create index if not exists idx_child_role_progress_role_id on public.child_role_progress (role_id);
create index if not exists idx_children_parent_id on public.children (parent_id);
create index if not exists idx_feedback_child_id on public.feedback (child_id);
create index if not exists idx_feedback_parent_id on public.feedback (parent_id);
create index if not exists idx_journals_mission_log_id on public.journals (mission_log_id);
create index if not exists idx_mission_logs_child_id on public.mission_logs (child_id);
create index if not exists idx_mission_logs_mission_id on public.mission_logs (mission_id);
create index if not exists idx_mission_logs_role_id on public.mission_logs (role_id);
create index if not exists idx_missions_master_achievement_reward_id on public.missions_master (achievement_reward_id);
create index if not exists idx_missions_master_role_id on public.missions_master (role_id);
create index if not exists idx_notifications_parent_id on public.notifications (parent_id);
create index if not exists idx_reflections_mission_log_id on public.reflections (mission_log_id);
create index if not exists idx_transactions_parent_id on public.transactions (parent_id);
create index if not exists notifications_child_id_idx on public.notifications (child_id);

-- RLS dan kebijakan -----------------------------------------------------------
alter table public.parents enable row level security;
alter table public.children enable row level security;
alter table public.questionnaires enable row level security;
alter table public.roles_master enable row level security;
alter table public.achievements_master enable row level security;
alter table public.certifications_master enable row level security;
alter table public.missions_master enable row level security;
alter table public.mission_logs enable row level security;
alter table public.child_role_progress enable row level security;
alter table public.child_stats enable row level security;
alter table public.child_achievements enable row level security;
alter table public.child_certifications enable row level security;
alter table public.journals enable row level security;
alter table public.reflections enable row level security;
alter table public.notifications enable row level security;
alter table public.ai_chats enable row level security;
alter table public.feedback enable row level security;
alter table public.transactions enable row level security;

do $$
declare
  p record;
begin
  for p in
    select * from (values
      ('parents', 'Parents access own profile', 'all', 'public',
       '(select auth.uid()) = id', null),
      ('children', 'Parents access own children', 'all', 'public',
       '(select auth.uid()) = parent_id', null),
      ('questionnaires', 'Parents access child questionnaires', 'all', 'public',
       'child_id in (select children.id from public.children where children.parent_id = (select auth.uid()))', null),
      ('child_role_progress', 'Parents access child role progress', 'all', 'public',
       'child_id in (select children.id from public.children where children.parent_id = (select auth.uid()))', null),
      ('child_stats', 'Parents access own child stats', 'all', 'authenticated',
       'child_id in (select children.id from public.children where children.parent_id = (select auth.uid()))',
       'child_id in (select children.id from public.children where children.parent_id = (select auth.uid()))'),
      ('child_achievements', 'Parents access own child achievements', 'all', 'authenticated',
       'child_id in (select children.id from public.children where children.parent_id = (select auth.uid()))',
       'child_id in (select children.id from public.children where children.parent_id = (select auth.uid()))'),
      ('child_certifications', 'Parents access own child certifications', 'all', 'authenticated',
       'child_id in (select children.id from public.children where children.parent_id = (select auth.uid()))',
       'child_id in (select children.id from public.children where children.parent_id = (select auth.uid()))'),
      ('mission_logs', 'Parents access own mission logs', 'all', 'authenticated',
       'child_id in (select children.id from public.children where children.parent_id = (select auth.uid()))',
       'child_id in (select children.id from public.children where children.parent_id = (select auth.uid()))'),
      ('journals', 'Parents access own journals', 'all', 'authenticated',
       'mission_log_id in (select ml.id from public.mission_logs ml join public.children c on c.id = ml.child_id where c.parent_id = (select auth.uid()))',
       'mission_log_id in (select ml.id from public.mission_logs ml join public.children c on c.id = ml.child_id where c.parent_id = (select auth.uid()))'),
      ('reflections', 'Parents access own reflections', 'all', 'authenticated',
       'mission_log_id in (select ml.id from public.mission_logs ml join public.children c on c.id = ml.child_id where c.parent_id = (select auth.uid()))',
       'mission_log_id in (select ml.id from public.mission_logs ml join public.children c on c.id = ml.child_id where c.parent_id = (select auth.uid()))'),
      ('notifications', 'Parents access own notifications', 'all', 'authenticated',
       'parent_id = (select auth.uid())', 'parent_id = (select auth.uid())'),
      ('ai_chats', 'Parents access own chats', 'all', 'public',
       '(select auth.uid()) = parent_id', null),
      ('transactions', 'Parents access own transactions', 'all', 'authenticated',
       'parent_id = (select auth.uid())', 'parent_id = (select auth.uid())'),
      ('feedback', 'Parents read own feedback', 'select', 'authenticated',
       'parent_id = (select auth.uid())', null),
      ('roles_master', 'Enable select for authenticated users', 'select', 'authenticated', 'true', null),
      ('achievements_master', 'Enable select for authenticated users', 'select', 'authenticated', 'true', null),
      ('certifications_master', 'Enable select for authenticated users', 'select', 'authenticated', 'true', null),
      ('missions_master', 'Enable select for authenticated users', 'select', 'authenticated', 'true', null)
    ) as t(tbl, name, cmd, role, qual, chk)
  loop
    if not exists (select 1 from pg_policies
                    where schemaname = 'public' and tablename = p.tbl
                      and policyname = p.name) then
      execute format('create policy %I on public.%I for %s to %s using (%s)%s',
        p.name, p.tbl, p.cmd, p.role, p.qual,
        case when p.chk is null then '' else format(' with check (%s)', p.chk) end);
    end if;
  end loop;
  if not exists (select 1 from pg_policies where schemaname = 'public'
                  and tablename = 'feedback' and policyname = 'Parents insert own feedback') then
    create policy "Parents insert own feedback" on public.feedback
      for insert to authenticated with check (parent_id = (select auth.uid()));
  end if;
end $$;

-- Trigger lama ---------------------------------------------------------------
create or replace function public.grant_achievement_on_completion()
returns trigger language plpgsql set search_path to '' as $$
declare
  reward_id text;
begin
  if new.status = 'completed' and old.status != 'completed' then
    select achievement_reward_id into reward_id
      from public.missions_master where id = new.mission_id::uuid;
    if reward_id is not null then
      insert into public.child_achievements (child_id, achievement_id)
      values (new.child_id, reward_id)
      on conflict do nothing;
    end if;
  end if;
  return new;
end;
$$;

create or replace function public.notify_mission_completed()
returns trigger language plpgsql security definer set search_path to 'public' as $$
declare
  v_parent_id uuid;
  v_title_id text;
  v_title_en text;
begin
  if new.status = 'completed' then
    select parent_id into v_parent_id from public.children where id = new.child_id;
    select title_id, title_en into v_title_id, v_title_en
      from public.missions_master where id = new.mission_id;
    if v_parent_id is not null then
      insert into public.notifications (parent_id, child_id, type, title_id, title_en, desc_id, desc_en)
      values (v_parent_id, new.child_id, 'mission_completed',
        'Misi Selesai! 🎉', 'Mission Completed! 🎉',
        coalesce(v_title_id, 'Misi') || ' berhasil diselesaikan, +' || coalesce(new.earned_xp, 0) || ' XP.',
        coalesce(v_title_en, 'Mission') || ' completed, +' || coalesce(new.earned_xp, 0) || ' XP.');
    end if;
  end if;
  return new;
end;
$$;

create or replace function public.notify_achievement_unlocked()
returns trigger language plpgsql security definer set search_path to 'public' as $$
declare
  v_parent_id uuid;
  v_title_id text;
  v_title_en text;
begin
  select parent_id into v_parent_id from public.children where id = new.child_id;
  select title_id, title_en into v_title_id, v_title_en
    from public.achievements_master where id = new.achievement_id;
  if v_parent_id is not null then
    insert into public.notifications (parent_id, child_id, type, title_id, title_en, desc_id, desc_en)
    values (v_parent_id, new.child_id, 'achievement',
      'Lencana Baru! 🏅', 'New Badge! 🏅',
      'Dapat lencana ' || coalesce(v_title_id, 'baru') || '.',
      'Earned the ' || coalesce(v_title_en, 'new') || ' badge.');
  end if;
  return new;
end;
$$;

create or replace function public.notify_certificate_issued()
returns trigger language plpgsql security definer set search_path to 'public' as $$
declare
  v_parent_id uuid;
  v_title_id text;
  v_title_en text;
begin
  select parent_id into v_parent_id from public.children where id = new.child_id;
  select title_id, title_en into v_title_id, v_title_en
    from public.certifications_master where id = new.certification_id;
  if v_parent_id is not null then
    insert into public.notifications (parent_id, child_id, type, title_id, title_en, desc_id, desc_en)
    values (v_parent_id, new.child_id, 'certificate',
      'Sertifikat Baru! 🎓', 'New Certificate! 🎓',
      'Sertifikat ' || coalesce(v_title_id, 'baru') || ' berhasil didapat.',
      'Earned the ' || coalesce(v_title_en, 'new') || ' certificate.');
  end if;
  return new;
end;
$$;

do $$
begin
  if not exists (select 1 from pg_trigger where tgname = 'trigger_mission_completed') then
    create trigger trigger_mission_completed after update on public.mission_logs
      for each row execute function public.grant_achievement_on_completion();
  end if;
  if not exists (select 1 from pg_trigger where tgname = 'trg_notify_mission_completed') then
    create trigger trg_notify_mission_completed after insert on public.mission_logs
      for each row execute function public.notify_mission_completed();
  end if;
  if not exists (select 1 from pg_trigger where tgname = 'trg_notify_achievement_unlocked') then
    create trigger trg_notify_achievement_unlocked after insert on public.child_achievements
      for each row execute function public.notify_achievement_unlocked();
  end if;
  if not exists (select 1 from pg_trigger where tgname = 'trg_notify_certificate_issued') then
    create trigger trg_notify_certificate_issued after insert on public.child_certifications
      for each row execute function public.notify_certificate_issued();
  end if;
end $$;

-- Storage --------------------------------------------------------------------
insert into storage.buckets (id, name, public) values
  ('mission-assets', 'mission-assets', true),
  ('user_photo', 'user_photo', true)
on conflict (id) do nothing;

do $$
begin
  if not exists (select 1 from pg_policies where schemaname = 'storage' and policyname = 'Boleh lihat foto di mission-assets') then
    create policy "Boleh lihat foto di mission-assets" on storage.objects
      for select using (bucket_id = 'mission-assets');
  end if;
  if not exists (select 1 from pg_policies where schemaname = 'storage' and policyname = 'Boleh lihat foto di user_photo') then
    create policy "Boleh lihat foto di user_photo" on storage.objects
      for select using (bucket_id = 'user_photo');
  end if;
  if not exists (select 1 from pg_policies where schemaname = 'storage' and policyname = 'Upload ke folder sendiri di mission-assets') then
    create policy "Upload ke folder sendiri di mission-assets" on storage.objects
      for insert to authenticated
      with check (bucket_id = 'mission-assets' and (storage.foldername(name))[1] = auth.uid()::text);
  end if;
  if not exists (select 1 from pg_policies where schemaname = 'storage' and policyname = 'Upload ke folder sendiri di user_photo') then
    create policy "Upload ke folder sendiri di user_photo" on storage.objects
      for insert to authenticated
      with check (bucket_id = 'user_photo' and (storage.foldername(name))[1] = auth.uid()::text);
  end if;
  if not exists (select 1 from pg_policies where schemaname = 'storage' and policyname = 'Update foto di folder sendiri di mission-assets') then
    create policy "Update foto di folder sendiri di mission-assets" on storage.objects
      for update to authenticated
      using (bucket_id = 'mission-assets' and (storage.foldername(name))[1] = auth.uid()::text);
  end if;
  if not exists (select 1 from pg_policies where schemaname = 'storage' and policyname = 'Update foto di folder sendiri di user_photo') then
    create policy "Update foto di folder sendiri di user_photo" on storage.objects
      for update to authenticated
      using (bucket_id = 'user_photo' and (storage.foldername(name))[1] = auth.uid()::text);
  end if;
end $$;
