-- Decision #58: medications get a `purpose` ("Tansiyon ilacı") separate from the name
-- ("Amlodipin 5 mg"); the demo family's four medications become concrete examples.

alter table public.medications add column purpose text;

update public.medications as m
   set name = v.name, purpose = v.purpose, dose_text = '1 tablet', instructions = v.instructions,
       times = v.times::time[], is_critical = v.is_critical
  from (values
    ('66666666-6666-4666-8666-000000000001'::uuid, 'Amlodipin 5 mg', 'Tansiyon ilacı',
     'Günde 1 kez, sabahları 1 tablet (aç veya tok karnına).', '{08:00}', true),
    ('66666666-6666-4666-8666-000000000002'::uuid, 'Pantoprazol 40 mg', 'Mide koruyucu',
     'Günde 1 kez, sabah kahvaltıdan 30 dakika önce 1 tablet (aç karnına).', '{07:30}', false),
    ('66666666-6666-4666-8666-000000000003'::uuid, 'Asetilsalisilik asit 100 mg', 'Kan sulandırıcı',
     'Günde 1 kez, öğle yemeğinden sonra 1 tablet (tok karnına).', '{13:30}', true),
    ('66666666-6666-4666-8666-000000000004'::uuid, 'Atorvastatin 20 mg', 'Kolesterol ilacı',
     'Günde 1 kez, akşamları yatmadan önce 1 tablet.', '{22:00}', false)
  ) as v (id, name, purpose, instructions, times, is_critical)
 where m.id = v.id;

-- Demo day follows the new 07:30 Pantoprazol time. Replaces 20261129001900.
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

  -- Pantoprazol (07:30) was given; the critical 08:00 Amlodipin dose stays unmarked
  -- so the missed-dose banner and notification show (Decision #57, FR-20).
  at_local := (today + time '07:30') at time zone 'Europe/Istanbul';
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
