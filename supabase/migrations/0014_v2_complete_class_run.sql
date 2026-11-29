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
