-- CareBridge AI: access control (TRD §5)
-- anon gets nothing; authenticated gets only what each role needs; RLS on every table.

-- Helpers ----------------------------------------------------------------------

create or replace function public.member_role_of(rid uuid)
returns public.member_role
language sql stable security definer set search_path = ''
as $$
  select m.role from public.circle_members m
  where m.recipient_id = rid and m.user_id = auth.uid();
$$;

create or replace function public.is_circle_member(rid uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.circle_members m
    where m.recipient_id = rid and m.user_id = auth.uid()
  );
$$;

create or replace function public.can_write_care(rid uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select coalesce(public.member_role_of(rid) in ('organizer', 'caregiver'), false);
$$;

create or replace function public.is_organizer(rid uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select coalesce(public.member_role_of(rid) = 'organizer', false);
$$;

-- Profiles are created for every new auth user.
create or replace function public.handle_new_user()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name, color)
  values (
    new.id,
    coalesce(nullif(new.raw_user_meta_data ->> 'full_name', ''), split_part(new.email, '@', 1)),
    new.raw_user_meta_data ->> 'color'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Grants -----------------------------------------------------------------------

revoke all on all tables in schema public from anon;
revoke all on all tables in schema public from authenticated;
revoke execute on all functions in schema public from anon, public;
alter default privileges in schema public revoke all on tables from anon;
alter default privileges in schema public revoke execute on functions from anon, public;

-- The Edge Functions run as service_role; grant it explicitly in case auto-expose is off.
grant all on all tables in schema public to service_role;
grant execute on all functions in schema public to service_role;

grant select on all tables in schema public to authenticated;

grant update (full_name, color) on public.profiles to authenticated;
grant update (name, relation_label, birth_year, blood_type, family_doctor, emergency_phone)
  on public.care_recipients to authenticated;
grant update (role, is_professional, simple_mode), delete on public.circle_members to authenticated;
grant insert, update, delete on public.attention_items to authenticated;
grant insert, update, delete on public.care_schedule to authenticated;
grant insert, update, delete on public.medications to authenticated;
grant insert on public.messages to authenticated;
grant update (status) on public.ai_extractions to authenticated;
grant insert, update on public.tasks to authenticated;
grant insert on public.observations to authenticated;
grant insert, update (status, marked_by, marked_at, note) on public.dose_logs to authenticated;
grant insert, update (status, accepted_at) on public.handoffs to authenticated;
grant update (read_at) on public.notifications to authenticated;
-- invites and activity_log: read via RLS, written only through functions/triggers.

grant execute on function public.member_role_of(uuid) to authenticated;
grant execute on function public.is_circle_member(uuid) to authenticated;
grant execute on function public.can_write_care(uuid) to authenticated;
grant execute on function public.is_organizer(uuid) to authenticated;

-- Row level security -------------------------------------------------------------

alter table public.profiles enable row level security;
alter table public.care_recipients enable row level security;
alter table public.circle_members enable row level security;
alter table public.invites enable row level security;
alter table public.attention_items enable row level security;
alter table public.care_schedule enable row level security;
alter table public.messages enable row level security;
alter table public.ai_extractions enable row level security;
alter table public.tasks enable row level security;
alter table public.observations enable row level security;
alter table public.medications enable row level security;
alter table public.dose_logs enable row level security;
alter table public.handoffs enable row level security;
alter table public.notifications enable row level security;
alter table public.activity_log enable row level security;

-- profiles: yourself and people who share a circle with you
create policy profiles_select on public.profiles for select to authenticated
  using (
    id = auth.uid()
    or exists (
      select 1 from public.circle_members mine
      join public.circle_members theirs on theirs.recipient_id = mine.recipient_id
      where mine.user_id = auth.uid() and theirs.user_id = profiles.id
    )
  );
create policy profiles_update on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

-- care_recipients
create policy recipients_select on public.care_recipients for select to authenticated
  using (public.is_circle_member(id));
create policy recipients_update on public.care_recipients for update to authenticated
  using (public.is_organizer(id)) with check (public.is_organizer(id));

-- circle_members (inserted only via create_care_recipient / redeem_invite)
create policy members_select on public.circle_members for select to authenticated
  using (public.is_circle_member(recipient_id));
create policy members_update on public.circle_members for update to authenticated
  using (public.is_organizer(recipient_id)) with check (public.is_organizer(recipient_id));
create policy members_delete on public.circle_members for delete to authenticated
  using (public.is_organizer(recipient_id) and user_id <> auth.uid());

-- invites: organizers only
create policy invites_select on public.invites for select to authenticated
  using (public.is_organizer(recipient_id));

-- attention_items, care_schedule, medications: everyone reads, organizer writes
create policy attention_select on public.attention_items for select to authenticated
  using (public.is_circle_member(recipient_id));
create policy attention_write on public.attention_items for all to authenticated
  using (public.is_organizer(recipient_id)) with check (public.is_organizer(recipient_id));

create policy schedule_select on public.care_schedule for select to authenticated
  using (public.is_circle_member(recipient_id));
create policy schedule_write on public.care_schedule for all to authenticated
  using (public.is_organizer(recipient_id)) with check (public.is_organizer(recipient_id));

create policy medications_select on public.medications for select to authenticated
  using (public.is_circle_member(recipient_id));
create policy medications_write on public.medications for all to authenticated
  using (public.is_organizer(recipient_id)) with check (public.is_organizer(recipient_id));

-- messages: organizers and caregivers post as themselves
create policy messages_select on public.messages for select to authenticated
  using (public.is_circle_member(recipient_id));
create policy messages_insert on public.messages for insert to authenticated
  with check (author_id = auth.uid() and public.can_write_care(recipient_id));

-- ai_extractions: written by the Edge Function (service role); the requester or an organizer may discard/confirm
create policy extractions_select on public.ai_extractions for select to authenticated
  using (public.is_circle_member(recipient_id));
create policy extractions_update on public.ai_extractions for update to authenticated
  using (
    status = 'proposed'
    and (created_by = auth.uid() or public.is_organizer(recipient_id))
  )
  with check (created_by = auth.uid() or public.is_organizer(recipient_id));

-- tasks, observations
create policy tasks_select on public.tasks for select to authenticated
  using (public.is_circle_member(recipient_id));
create policy tasks_insert on public.tasks for insert to authenticated
  with check (public.can_write_care(recipient_id) and created_by = auth.uid());
create policy tasks_update on public.tasks for update to authenticated
  using (public.can_write_care(recipient_id)) with check (public.can_write_care(recipient_id));

create policy observations_select on public.observations for select to authenticated
  using (public.is_circle_member(recipient_id));
create policy observations_insert on public.observations for insert to authenticated
  with check (public.can_write_care(recipient_id) and created_by = auth.uid());

-- dose_logs
create policy doses_select on public.dose_logs for select to authenticated
  using (public.is_circle_member(recipient_id));
create policy doses_insert on public.dose_logs for insert to authenticated
  with check (public.can_write_care(recipient_id));
create policy doses_update on public.dose_logs for update to authenticated
  using (public.can_write_care(recipient_id)) with check (public.can_write_care(recipient_id));

-- handoffs: organizer starts one manually; the receiving member opens/accepts it
create policy handoffs_select on public.handoffs for select to authenticated
  using (public.is_circle_member(recipient_id));
create policy handoffs_insert on public.handoffs for insert to authenticated
  with check (public.is_organizer(recipient_id) and trigger = 'manual');
create policy handoffs_update on public.handoffs for update to authenticated
  using (
    public.is_organizer(recipient_id)
    or exists (select 1 from public.circle_members m where m.id = to_member and m.user_id = auth.uid())
  )
  with check (public.is_circle_member(recipient_id));

-- notifications: own only
create policy notifications_select on public.notifications for select to authenticated
  using (user_id = auth.uid());
create policy notifications_update on public.notifications for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- activity_log: read-only for members
create policy activity_select on public.activity_log for select to authenticated
  using (public.is_circle_member(recipient_id));
