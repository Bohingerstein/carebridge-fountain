-- FR-16: remind organizers 7 days and 1 day before report deadlines and appointments.
-- Runs daily at 09:00 Europe/Istanbul (06:00 UTC). Idempotent per task and lead time.

create or replace function public.deadline_reminder()
returns int
language plpgsql security definer set search_path = ''
as $$
declare
  today date := (now() at time zone 'Europe/Istanbul')::date;
  t record;
  lead int;
  created int := 0;
begin
  for t in
    select id, recipient_id, title, type, due_at
      from public.tasks
     where status = 'pending'
       and type in ('report_deadline', 'appointment')
       and due_at is not null
       and (due_at at time zone 'Europe/Istanbul')::date in (today + 1, today + 7)
  loop
    lead := (t.due_at at time zone 'Europe/Istanbul')::date - today;
    insert into public.notifications (recipient_id, user_id, type, payload)
    select t.recipient_id, m.user_id, 'deadline',
           jsonb_build_object('task_id', t.id, 'title', t.title, 'task_type', t.type, 'days', lead, 'due_at', t.due_at)
      from public.circle_members m
     where m.recipient_id = t.recipient_id
       and m.role = 'organizer'
       and not exists (
         select 1 from public.notifications n
          where n.user_id = m.user_id and n.type = 'deadline'
            and n.payload ->> 'task_id' = t.id::text and (n.payload ->> 'days')::int = lead
       );
    get diagnostics lead = row_count;
    created := created + lead;
  end loop;
  return created;
end;
$$;

revoke execute on function public.deadline_reminder() from public, anon, authenticated;

select cron.schedule('deadline-reminder', '0 6 * * *', 'select public.deadline_reminder()');
