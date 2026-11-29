-- FR-20: a critical dose still unmarked 30 minutes after its time notifies organizers
-- and viewers once. Slots come from medications.times (Decision #51); runs every 5 min.

create or replace function public.missed_dose_check(p_now timestamptz default now())
returns int
language plpgsql security definer set search_path = ''
as $$
declare
  today date := (p_now at time zone 'Europe/Istanbul')::date;
  created int;
begin
  with slots as (
    select med.id as medication_id, med.recipient_id, med.name, med.created_at,
           (today + t) at time zone 'Europe/Istanbul' as scheduled_at
      from public.medications med
      cross join lateral unnest(med.times) as t
     where med.active and med.is_critical
  ), missed as (
    select s.*
      from slots s
     where s.scheduled_at + interval '30 minutes' <= p_now
       and s.scheduled_at >= s.created_at
       and not exists (
         select 1 from public.dose_logs d
          where d.medication_id = s.medication_id
            and d.scheduled_at = s.scheduled_at
            and d.status is not null
       )
  )
  insert into public.notifications (recipient_id, user_id, type, payload)
  select s.recipient_id, m.user_id, 'missed_dose',
         jsonb_build_object('medication_id', s.medication_id, 'medication', s.name, 'scheduled_at', s.scheduled_at)
    from missed s
    join public.circle_members m on m.recipient_id = s.recipient_id and m.role in ('organizer', 'viewer')
   where not exists (
     select 1 from public.notifications n
      where n.user_id = m.user_id and n.type = 'missed_dose'
        and n.payload ->> 'medication_id' = s.medication_id::text
        and (n.payload ->> 'scheduled_at')::timestamptz = s.scheduled_at
   );
  get diagnostics created = row_count;
  return created;
end;
$$;

revoke execute on function public.missed_dose_check(timestamptz) from public, anon, authenticated;

select cron.schedule('missed-dose-check', '*/5 * * * *', 'select public.missed_dose_check()');
