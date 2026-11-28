-- Care handoff creation (TRD FR-14, §7): on schedule via pg_cron and manually by an organizer.

-- Latest handover moment at or before p_at (Europe/Istanbul) and who takes over then.
create or replace function public.latest_handover(p_recipient_id uuid, p_at timestamptz default now())
returns table (member_id uuid, at timestamptz)
language sql stable security definer set search_path = ''
as $$
  with local_now as (
    select (p_at at time zone 'Europe/Istanbul') as ts
  ),
  week_start as (
    select date_trunc('week', ts)::date as monday, ts from local_now
  ),
  candidates as (
    -- this week's and last week's occurrence of every handover row
    select s.member_id,
           ((w.monday + (s.weekday - 1) + k * 7) + s.handover_time) at time zone 'Europe/Istanbul' as at
      from public.care_schedule s, week_start w, (values (0), (-1)) as wk(k)
     where s.recipient_id = p_recipient_id
  )
  select member_id, at from candidates where at <= p_at order by at desc limit 1;
$$;

-- Creates the handoff for the most recent scheduled handover (within the last 7 days)
-- if it does not exist yet, and notifies the receiving member. Called by pg_cron.
create or replace function public.create_due_handoffs()
returns int
language plpgsql security definer set search_path = ''
as $$
declare
  r record;
  h record;
  prev timestamptz;
  created int := 0;
  new_id uuid;
begin
  for r in select distinct recipient_id from public.care_schedule loop
    select * into h from public.latest_handover(r.recipient_id, now());
    if h.member_id is null or h.at < now() - interval '7 days' then
      continue;
    end if;
    if exists (select 1 from public.handoffs where recipient_id = r.recipient_id and scheduled_at = h.at) then
      continue;
    end if;

    select at into prev from public.latest_handover(r.recipient_id, h.at - interval '1 second');

    insert into public.handoffs (recipient_id, from_member, to_member, scheduled_at, window_start, trigger)
    values (
      r.recipient_id,
      (select member_id from public.latest_handover(r.recipient_id, h.at - interval '1 second')),
      h.member_id,
      h.at,
      coalesce(prev, h.at - interval '7 days'),
      'schedule'
    )
    returning id into new_id;

    insert into public.notifications (recipient_id, user_id, type, payload)
    select r.recipient_id, m.user_id, 'handoff', jsonb_build_object('handoff_id', new_id)
      from public.circle_members m where m.id = h.member_id;
    created := created + 1;
  end loop;
  return created;
end;
$$;

-- Organizer hands over now to p_to_member. Window starts at the previous handoff (or 7 days ago).
create or replace function public.start_handoff(p_recipient_id uuid, p_to_member uuid)
returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  new_id uuid;
  last_at timestamptz;
begin
  if not public.is_organizer(p_recipient_id) then
    raise exception 'only organizers can start a handoff' using errcode = '42501';
  end if;
  if not exists (select 1 from public.circle_members where id = p_to_member and recipient_id = p_recipient_id) then
    raise exception 'member not in circle' using errcode = '22023';
  end if;

  select max(scheduled_at) into last_at from public.handoffs where recipient_id = p_recipient_id;

  insert into public.handoffs (recipient_id, from_member, to_member, scheduled_at, window_start, trigger, created_by)
  values (
    p_recipient_id,
    (select member_id from public.latest_handover(p_recipient_id, now())),
    p_to_member,
    now(),
    coalesce(last_at, now() - interval '7 days'),
    'manual',
    auth.uid()
  )
  returning id into new_id;

  insert into public.notifications (recipient_id, user_id, type, payload)
  select p_recipient_id, m.user_id, 'handoff', jsonb_build_object('handoff_id', new_id)
    from public.circle_members m where m.id = p_to_member;

  return new_id;
end;
$$;

revoke execute on function public.latest_handover(uuid, timestamptz) from public, anon, authenticated;
revoke execute on function public.create_due_handoffs() from public, anon, authenticated;
revoke execute on function public.start_handoff(uuid, uuid) from public, anon;
grant execute on function public.start_handoff(uuid, uuid) to authenticated;
grant execute on function public.latest_handover(uuid, timestamptz) to service_role;

-- Schedule (TRD §7): every 5 minutes.
create extension if not exists pg_cron;
select cron.schedule('handoff-scheduler', '*/5 * * * *', 'select public.create_due_handoffs()');
