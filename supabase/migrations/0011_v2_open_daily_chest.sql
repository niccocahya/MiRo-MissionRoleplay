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
