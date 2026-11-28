-- CareBridge AI: RPCs and audit triggers (TRD §3 FR-04, FR-09, FR-11; §5)

-- Audit log ----------------------------------------------------------------------

create or replace function public.log_activity()
returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  row_new jsonb := case when tg_op <> 'DELETE' then to_jsonb(new) end;
  row_old jsonb := case when tg_op <> 'INSERT' then to_jsonb(old) end;
  changes jsonb;
begin
  if tg_op = 'UPDATE' then
    select jsonb_object_agg(n.key, jsonb_build_object('old', row_old -> n.key, 'new', n.value))
      into changes
      from jsonb_each(row_new) n
     where row_old -> n.key is distinct from n.value;
    if changes is null then
      return new;
    end if;
  else
    changes := coalesce(row_new, row_old);
  end if;

  insert into public.activity_log (recipient_id, entity, entity_id, action, actor_id, diff)
  values (
    (coalesce(row_new, row_old) ->> 'recipient_id')::uuid,
    tg_table_name,
    (coalesce(row_new, row_old) ->> 'id')::uuid,
    lower(tg_op),
    auth.uid(),
    changes
  );
  return coalesce(new, old);
end;
$$;

create trigger audit_tasks after insert or update or delete on public.tasks
  for each row execute function public.log_activity();
create trigger audit_observations after insert or update or delete on public.observations
  for each row execute function public.log_activity();
create trigger audit_dose_logs after update on public.dose_logs
  for each row execute function public.log_activity();
create trigger audit_handoffs after insert or update on public.handoffs
  for each row execute function public.log_activity();
create trigger audit_attention_items after insert or update or delete on public.attention_items
  for each row execute function public.log_activity();
create trigger audit_medications after insert or update or delete on public.medications
  for each row execute function public.log_activity();
create trigger audit_circle_members after insert or update or delete on public.circle_members
  for each row execute function public.log_activity();

-- Who/when stamps: set on the server, never trusted from the client ----------------

create or replace function public.stamp_changes()
returns trigger
language plpgsql set search_path = ''
as $$
begin
  if tg_table_name = 'tasks' then
    if new.status = 'done' and old.status is distinct from 'done' then
      new.completed_by := auth.uid();
      new.completed_at := now();
    elsif new.status <> 'done' then
      new.completed_by := null;
      new.completed_at := null;
    end if;
  elsif tg_table_name = 'dose_logs' then
    if new.status is distinct from old.status then
      new.marked_by := auth.uid();
      new.marked_at := now();
    end if;
  elsif tg_table_name = 'ai_extractions' then
    if new.status = 'confirmed' and old.status <> 'confirmed' then
      new.confirmed_by := auth.uid();
      new.confirmed_at := now();
    end if;
  elsif tg_table_name = 'handoffs' then
    if new.status = 'accepted' and old.status <> 'accepted' then
      new.accepted_at := now();
    end if;
  end if;
  return new;
end;
$$;

create trigger stamp_tasks before update on public.tasks
  for each row execute function public.stamp_changes();
create trigger stamp_dose_logs before update on public.dose_logs
  for each row execute function public.stamp_changes();
create trigger stamp_ai_extractions before update on public.ai_extractions
  for each row execute function public.stamp_changes();
create trigger stamp_handoffs before update on public.handoffs
  for each row execute function public.stamp_changes();

create or replace function public.stamp_dose_insert()
returns trigger
language plpgsql set search_path = ''
as $$
begin
  if new.status is not null and auth.uid() is not null then
    new.marked_by := auth.uid();
    new.marked_at := now();
  end if;
  return new;
end;
$$;

create trigger stamp_dose_logs_insert before insert on public.dose_logs
  for each row execute function public.stamp_dose_insert();

-- Circle creation and invites -------------------------------------------------------

-- Creates a care recipient and makes the caller its organizer.
create or replace function public.create_care_recipient(
  p_name text,
  p_relation_label text default null
)
returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  rid uuid;
begin
  if auth.uid() is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;

  insert into public.care_recipients (name, relation_label, created_by)
  values (p_name, p_relation_label, auth.uid())
  returning id into rid;

  insert into public.circle_members (recipient_id, user_id, role, created_by)
  values (rid, auth.uid(), 'organizer', auth.uid());

  return rid;
end;
$$;

-- Organizer creates a 6-digit, single-use, non-expiring invite code.
create or replace function public.create_invite(
  p_recipient_id uuid,
  p_role public.member_role,
  p_is_professional boolean default false,
  p_simple_mode boolean default false
)
returns text
language plpgsql security definer set search_path = ''
as $$
declare
  new_code text;
begin
  if not public.is_organizer(p_recipient_id) then
    raise exception 'only organizers can invite' using errcode = '42501';
  end if;

  loop
    new_code := lpad((floor(random() * 1000000))::int::text, 6, '0');
    exit when not exists (select 1 from public.invites where code = new_code);
  end loop;

  insert into public.invites (recipient_id, code, role, is_professional, simple_mode, created_by)
  values (p_recipient_id, new_code, p_role, p_is_professional, p_simple_mode, auth.uid());

  return new_code;
end;
$$;

-- Organizer revokes an unused code.
create or replace function public.revoke_invite(p_invite_id uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  inv public.invites;
begin
  select * into inv from public.invites where id = p_invite_id;
  if inv.id is null or not public.is_organizer(inv.recipient_id) then
    raise exception 'invite not found' using errcode = 'P0002';
  end if;
  if inv.used_at is not null then
    raise exception 'invite already used' using errcode = '22023';
  end if;

  update public.invites set revoked_at = now() where id = p_invite_id and revoked_at is null;
end;
$$;

-- A signed-in user joins a circle with a code.
create or replace function public.redeem_invite(p_code text)
returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  inv public.invites;
begin
  if auth.uid() is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;

  select * into inv from public.invites
   where code = p_code and used_at is null and revoked_at is null
   for update;
  if inv.id is null then
    raise exception 'invalid or used code' using errcode = 'P0002';
  end if;

  insert into public.circle_members (recipient_id, user_id, role, is_professional, simple_mode, created_by)
  values (inv.recipient_id, auth.uid(), inv.role, inv.is_professional, inv.simple_mode, inv.created_by)
  on conflict (recipient_id, user_id) do nothing;

  update public.invites set used_by = auth.uid(), used_at = now() where id = inv.id;

  return inv.recipient_id;
end;
$$;

-- Confirming AI proposals -----------------------------------------------------------
-- SECURITY INVOKER on purpose: records are written with the user's own rights, so RLS
-- guarantees that nothing reaches the care tables without a member's confirmation.
--
-- p_items: the (possibly edited) proposal items the user approved, e.g.
-- [{"type":"appointment","title":"Doktor randevusu","due_at":"2026-11-30T10:00:00+03:00",
--   "assignee_member_id":"…","note":null}]

create or replace function public.confirm_extraction(p_extraction_id uuid, p_items jsonb)
returns jsonb
language plpgsql security invoker set search_path = ''
as $$
declare
  ext public.ai_extractions;
  item jsonb;
  assignee uuid;
  tasks_created int := 0;
  observations_created int := 0;
begin
  select * into ext from public.ai_extractions
   where id = p_extraction_id and status = 'proposed';
  if ext.id is null then
    raise exception 'proposal not found or already handled' using errcode = 'P0002';
  end if;
  if jsonb_typeof(p_items) <> 'array' then
    raise exception 'items must be an array' using errcode = '22023';
  end if;

  for item in select * from jsonb_array_elements(p_items) loop
    if item ->> 'type' = 'observation' then
      insert into public.observations
        (recipient_id, text, source_message_id, ai_generated, confirmed_by, created_by)
      values
        (ext.recipient_id, item ->> 'title', ext.message_id, true, auth.uid(), auth.uid());
      observations_created := observations_created + 1;
    else
      select m.id into assignee from public.circle_members m
       where m.id = nullif(item ->> 'assignee_member_id', '')::uuid
         and m.recipient_id = ext.recipient_id;

      insert into public.tasks
        (recipient_id, type, title, due_at, assignee_id, note,
         source_message_id, ai_generated, confirmed_by, created_by)
      values
        (ext.recipient_id, (item ->> 'type')::public.task_type, item ->> 'title',
         nullif(item ->> 'due_at', '')::timestamptz, assignee, item ->> 'note',
         ext.message_id, true, auth.uid(), auth.uid());
      tasks_created := tasks_created + 1;
    end if;
  end loop;

  update public.ai_extractions
     set status = 'confirmed'
   where id = ext.id;

  return jsonb_build_object('tasks', tasks_created, 'observations', observations_created);
end;
$$;

grant execute on function public.create_care_recipient(text, text) to authenticated;
grant execute on function public.create_invite(uuid, public.member_role, boolean, boolean) to authenticated;
grant execute on function public.revoke_invite(uuid) to authenticated;
grant execute on function public.redeem_invite(text) to authenticated;
grant execute on function public.confirm_extraction(uuid, jsonb) to authenticated;
revoke execute on function public.log_activity() from authenticated;
revoke execute on function public.stamp_changes() from authenticated;
revoke execute on function public.stamp_dose_insert() from authenticated;
revoke execute on function public.handle_new_user() from authenticated;
