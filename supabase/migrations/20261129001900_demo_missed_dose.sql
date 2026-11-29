-- Demo day (Decision #57): leave today's 08:00 critical dose unmarked so mockup 6's
-- missed-dose banner appears. Replaces the function from 20261129001400.

create or replace function public.reset_demo_day()
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  rid constant uuid := '22222222-2222-4222-8222-000000000001';
  ayse constant uuid := '11111111-1111-4111-8111-000000000001';
  nermin_user constant uuid := '11111111-1111-4111-8111-000000000004';
  nermin constant uuid := '33333333-3333-4333-8333-000000000004';
  today date := (now() at time zone 'Europe/Istanbul')::date;
  at_local timestamptz;
begin
  delete from public.ai_extractions where recipient_id = rid;
  delete from public.tasks where recipient_id = rid;
  delete from public.observations where recipient_id = rid;
  delete from public.dose_logs where recipient_id = rid;
  delete from public.messages where recipient_id = rid;
  delete from public.handoffs where recipient_id = rid;
  delete from public.notifications where recipient_id = rid;
  delete from public.activity_log where recipient_id = rid;

  -- Mockup 6: the critical blood-pressure dose stays unmarked so the missed-dose
  -- banner and notification show (FR-20); the stomach protector was given.
  at_local := (today + time '08:00') at time zone 'Europe/Istanbul';
  insert into public.dose_logs (recipient_id, medication_id, scheduled_at, status, marked_by, marked_at)
  values
    (rid, '66666666-6666-4666-8666-000000000002', at_local, 'given', nermin_user, at_local + interval '4 minutes');

  -- Personal care done, lunch pending (mockup 1 / 4)
  insert into public.tasks (recipient_id, type, title, due_at, assignee_id, status, note,
                            completed_by, completed_at, created_by)
  values
    (rid, 'task', 'Kişisel bakım', (today + time '10:00') at time zone 'Europe/Istanbul', nermin, 'done', null,
     nermin_user, (today + time '10:12') at time zone 'Europe/Istanbul', ayse),
    (rid, 'task', 'Öğle yemeği', (today + time '13:00') at time zone 'Europe/Istanbul', nermin, 'pending',
     'Tuzsuz, yumuşak', null, null, ayse),
    (rid, 'supply', 'Bez siparişi', null, null, 'pending', null, null, null, ayse);
end;
$$;

revoke execute on function public.reset_demo_day() from public, anon, authenticated;
