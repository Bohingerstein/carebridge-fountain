-- Notify the family when someone claims an unowned task (mockup 3: "Üstlendiğinde … haber verilir").
-- Recipients: every member except the claimer and professional caregivers.

create or replace function public.notify_task_claimed()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if old.assignee_id is null and new.assignee_id is not null then
    insert into public.notifications (recipient_id, user_id, type, payload)
    select new.recipient_id, m.user_id, 'task_claimed',
           jsonb_build_object('task_id', new.id, 'title', new.title, 'assignee_id', new.assignee_id)
      from public.circle_members m
     where m.recipient_id = new.recipient_id
       and m.id <> new.assignee_id
       and not m.is_professional;
  end if;
  return new;
end;
$$;

create trigger notify_task_claimed after update of assignee_id on public.tasks
  for each row execute function public.notify_task_claimed();

revoke execute on function public.notify_task_claimed() from public, anon, authenticated;

-- Demo day: rebuilds today's fictional activity relative to the current date (Europe/Istanbul).
-- Owner-only; run with: npx supabase db query --remote "select public.reset_demo_day()"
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

  -- Morning doses given by Nermin (mockup 1 / 6)
  at_local := (today + time '08:00') at time zone 'Europe/Istanbul';
  insert into public.dose_logs (recipient_id, medication_id, scheduled_at, status, marked_by, marked_at)
  values
    (rid, '66666666-6666-4666-8666-000000000001', at_local, 'given', nermin_user, at_local + interval '4 minutes'),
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
