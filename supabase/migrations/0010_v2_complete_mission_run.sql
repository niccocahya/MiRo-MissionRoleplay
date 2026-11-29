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
