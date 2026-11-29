-- Dikkat Listesi from messages (Karar #63): the AI may propose an attention item
-- taken from the user's own words; it is written only when the user confirms,
-- through confirm_extraction with the user's own rights (organizer RLS).

alter table public.attention_items
  add column source_message_id uuid references public.messages (id) on delete set null,
  add column ai_generated boolean not null default false,
  add column confirmed_by uuid references public.profiles (id);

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
  attention_created int := 0;
  attention_skipped int := 0;
  next_order int;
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
    if item ->> 'type' = 'attention' then
      -- Only organizers write the Dikkat Listesi (same rule as attention_write).
      if not public.is_organizer(ext.recipient_id) then
        attention_skipped := attention_skipped + 1;
        continue;
      end if;
      select coalesce(max(a.sort_order), 0) + 1 into next_order
        from public.attention_items a where a.recipient_id = ext.recipient_id;
      insert into public.attention_items
        (recipient_id, category, text, source, sort_order,
         source_message_id, ai_generated, confirmed_by, created_by)
      values
        (ext.recipient_id,
         coalesce(nullif(item ->> 'attention_category', ''), 'other')::public.attention_category,
         item ->> 'title',
         coalesce(nullif(item ->> 'attention_source', ''), 'family')::public.attention_source,
         next_order, ext.message_id, true, auth.uid(), auth.uid());
      attention_created := attention_created + 1;
    elsif item ->> 'type' = 'observation' then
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

  return jsonb_build_object(
    'tasks', tasks_created,
    'observations', observations_created,
    'attention', attention_created,
    'attention_skipped', attention_skipped);
end;
$$;

revoke execute on function public.confirm_extraction(uuid, jsonb) from public, anon;
grant execute on function public.confirm_extraction(uuid, jsonb) to authenticated;
