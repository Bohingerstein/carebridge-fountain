-- RLS check: an authenticated user outside the circle sees nothing.
-- Runs inside a transaction that is rolled back; no data is changed.
begin;
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"99999999-9999-4999-8999-999999999999","role":"authenticated"}', true);
select
  (select count(*) from public.care_recipients) as recipients,
  (select count(*) from public.circle_members)  as members,
  (select count(*) from public.medications)     as medications,
  (select count(*) from public.attention_items) as attention,
  (select count(*) from public.profiles)        as profiles,
  (select count(*) from public.activity_log)    as activity;
rollback;
