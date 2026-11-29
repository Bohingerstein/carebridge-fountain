-- CareBridge AI demo seed (fictional family only). Idempotent: safe to re-run.
-- Demo accounts (password for all: CareBridge2026!)
--   ayse@example.com    organizer, weekday care
--   mehmet@example.com  caregiver, doctor visits
--   zeynep@example.com  caregiver, weekend care
--   nermin@example.com  professional caregiver, simple mode
--   viewer@example.com  viewer (Can, grandson)

do $$
declare
  demo_users constant jsonb := '[
    {"id":"11111111-1111-4111-8111-000000000001","email":"ayse@example.com","full_name":"Ayşe","color":"#FFD9C2"},
    {"id":"11111111-1111-4111-8111-000000000002","email":"mehmet@example.com","full_name":"Mehmet","color":"#D7ECFF"},
    {"id":"11111111-1111-4111-8111-000000000003","email":"zeynep@example.com","full_name":"Zeynep","color":"#D3F1DF"},
    {"id":"11111111-1111-4111-8111-000000000004","email":"nermin@example.com","full_name":"Nermin","color":"#E4DBFF"},
    {"id":"11111111-1111-4111-8111-000000000005","email":"viewer@example.com","full_name":"Can","color":"#EAF0FD"}
  ]';
  u jsonb;
begin
  for u in select * from jsonb_array_elements(demo_users) loop
    insert into auth.users (
      instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
      raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
      confirmation_token, recovery_token, email_change_token_new, email_change
    ) values (
      '00000000-0000-0000-0000-000000000000', (u ->> 'id')::uuid, 'authenticated', 'authenticated',
      u ->> 'email', extensions.crypt('CareBridge2026!', extensions.gen_salt('bf')), now(),
      '{"provider":"email","providers":["email"]}',
      jsonb_build_object('full_name', u ->> 'full_name', 'color', u ->> 'color'),
      now(), now(), '', '', '', ''
    ) on conflict (id) do nothing;

    insert into auth.identities (
      id, user_id, provider_id, provider, identity_data, last_sign_in_at, created_at, updated_at
    ) values (
      (u ->> 'id')::uuid, (u ->> 'id')::uuid, u ->> 'id', 'email',
      jsonb_build_object('sub', u ->> 'id', 'email', u ->> 'email', 'email_verified', true),
      now(), now(), now()
    ) on conflict (provider_id, provider) do nothing;
  end loop;
end $$;

-- Care recipient -----------------------------------------------------------------------

insert into public.care_recipients
  (id, name, relation_label, birth_year, blood_type, family_doctor, emergency_phone, created_by)
values
  ('22222222-2222-4222-8222-000000000001', 'Fatma Hanım', 'Annem', 1948, 'A Rh+',
   'Dr. Selin Aydın', '+90 555 000 00 00', '11111111-1111-4111-8111-000000000001')
on conflict (id) do nothing;

insert into public.circle_members (id, recipient_id, user_id, role, is_professional, simple_mode, created_by)
values
  ('33333333-3333-4333-8333-000000000001', '22222222-2222-4222-8222-000000000001', '11111111-1111-4111-8111-000000000001', 'organizer', false, false, '11111111-1111-4111-8111-000000000001'),
  ('33333333-3333-4333-8333-000000000002', '22222222-2222-4222-8222-000000000001', '11111111-1111-4111-8111-000000000002', 'caregiver', false, false, '11111111-1111-4111-8111-000000000001'),
  ('33333333-3333-4333-8333-000000000003', '22222222-2222-4222-8222-000000000001', '11111111-1111-4111-8111-000000000003', 'caregiver', false, false, '11111111-1111-4111-8111-000000000001'),
  ('33333333-3333-4333-8333-000000000004', '22222222-2222-4222-8222-000000000001', '11111111-1111-4111-8111-000000000004', 'caregiver', true,  true,  '11111111-1111-4111-8111-000000000001'),
  ('33333333-3333-4333-8333-000000000005', '22222222-2222-4222-8222-000000000001', '11111111-1111-4111-8111-000000000005', 'viewer',    false, false, '11111111-1111-4111-8111-000000000001')
on conflict (id) do nothing;

-- Dikkat Listesi (mockup 7) ------------------------------------------------------------------

insert into public.attention_items (id, recipient_id, category, text, source, sort_order, created_by)
values
  ('44444444-4444-4444-8444-000000000001', '22222222-2222-4222-8222-000000000001', 'avoid',      'Tuz, greyfurt',                  'family', 1, '11111111-1111-4111-8111-000000000001'),
  ('44444444-4444-4444-8444-000000000002', '22222222-2222-4222-8222-000000000001', 'allergy',    'Penisilin',                      'family', 2, '11111111-1111-4111-8111-000000000001'),
  ('44444444-4444-4444-8444-000000000003', '22222222-2222-4222-8222-000000000001', 'no_combine', 'Ağrı kesici + kan sulandırıcı',  'doctor', 3, '11111111-1111-4111-8111-000000000001')
on conflict (id) do nothing;

-- Care schedule: weekdays Ayşe, weekend Zeynep (handover Friday 18:30) -------------------

insert into public.care_schedule (id, recipient_id, weekday, handover_time, member_id, created_by)
values
  ('55555555-5555-4555-8555-000000000001', '22222222-2222-4222-8222-000000000001', 1, '08:00', '33333333-3333-4333-8333-000000000001', '11111111-1111-4111-8111-000000000001'),
  ('55555555-5555-4555-8555-000000000002', '22222222-2222-4222-8222-000000000001', 5, '18:30', '33333333-3333-4333-8333-000000000003', '11111111-1111-4111-8111-000000000001')
on conflict (id) do nothing;

-- Medications (mockup 6) ---------------------------------------------------------------------

insert into public.medications (id, recipient_id, name, purpose, dose_text, instructions, times, is_critical, created_by)
values
  ('66666666-6666-4666-8666-000000000001', '22222222-2222-4222-8222-000000000001', 'Amlodipin 5 mg',              'Tansiyon ilacı',   '1 tablet', 'Günde 1 kez, sabahları 1 tablet (aç veya tok karnına).',                '{08:00}', true,  '11111111-1111-4111-8111-000000000001'),
  ('66666666-6666-4666-8666-000000000002', '22222222-2222-4222-8222-000000000001', 'Pantoprazol 40 mg',           'Mide koruyucu',    '1 tablet', 'Günde 1 kez, sabah kahvaltıdan 30 dakika önce 1 tablet (aç karnına).', '{07:30}', false, '11111111-1111-4111-8111-000000000001'),
  ('66666666-6666-4666-8666-000000000003', '22222222-2222-4222-8222-000000000001', 'Asetilsalisilik asit 100 mg', 'Kan sulandırıcı',  '1 tablet', 'Günde 1 kez, öğle yemeğinden sonra 1 tablet (tok karnına).',           '{13:30}', true,  '11111111-1111-4111-8111-000000000001'),
  ('66666666-6666-4666-8666-000000000004', '22222222-2222-4222-8222-000000000001', 'Atorvastatin 20 mg',          'Kolesterol ilacı', '1 tablet', 'Günde 1 kez, akşamları yatmadan önce 1 tablet.',                       '{22:00}', false, '11111111-1111-4111-8111-000000000001')
on conflict (id) do nothing;
