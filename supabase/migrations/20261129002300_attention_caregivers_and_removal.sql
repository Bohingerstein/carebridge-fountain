-- Karar #64: caregivers may edit the Dikkat Listesi too (viewers still may not),
-- and a confirmed AI proposal may update or remove an existing item.

drop policy attention_write on public.attention_items;
create policy attention_write on public.attention_items for all to authenticated
  using (public.can_write_care(recipient_id)) with check (public.can_write_care(recipient_id));

create or replace function public.confirm_extraction(p_extraction_id uuid, p_items jsonb)
returns jsonb
language plpgsql security invoker set search_path = ''
as $$
declare
  ext public.ai_extractions;
  item jsonb;
  assignee uuid;
  target uuid;
  tasks_created int := 0;
  observations_created int := 0;
  attention_created int := 0;
  attention_updated int := 0;
  attention_removed int := 0;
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
  if exists (select 1 from jsonb_array_elements(p_items) e where e ->> 'type' like 'attention%')
     and not public.can_write_care(ext.recipient_id) then
    raise exception 'not allowed to change the attention list' using errcode = '42501';
  end if;

  for item in select * from jsonb_array_elements(p_items) loop
    if item ->> 'type' = 'attention' then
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

    elsif item ->> 'type' in ('attention_update', 'attention_remove') then
      -- The item must belong to this recipient; RLS checks the write right.
      select a.id into target from public.attention_items a
       where a.id = nullif(item ->> 'attention_id', '')::uuid
         and a.recipient_id = ext.recipient_id;
      if target is null then
        raise exception 'attention item not found' using errcode = 'P0002';
      end if;
      if item ->> 'type' = 'attention_remove' then
        delete from public.attention_items where id = target;
        attention_removed := attention_removed + 1;
      else
        update public.attention_items
           set text = item ->> 'title',
               category = coalesce(nullif(item ->> 'attention_category', ''), category::text)::public.attention_category,
               source = coalesce(nullif(item ->> 'attention_source', ''), source::text)::public.attention_source,
               source_message_id = ext.message_id,
               ai_generated = true,
               confirmed_by = auth.uid()
         where id = target;
        attention_updated := attention_updated + 1;
      end if;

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
    'attention_added', attention_created,
    'attention_updated', attention_updated,
    'attention_removed', attention_removed);
end;
$$;

revoke execute on function public.confirm_extraction(uuid, jsonb) from public, anon;
grant execute on function public.confirm_extraction(uuid, jsonb) to authenticated;
