-- Fix: PostgREST upsert updates every provided column on conflict, but authenticated may
-- only update dose status columns. mark_dose inserts or updates the status only.
-- SECURITY INVOKER: RLS (can_write_care) and column grants still apply.

create or replace function public.mark_dose(
  p_medication_id uuid,
  p_scheduled_at timestamptz,
  p_status public.dose_status
)
returns void
language sql security invoker set search_path = ''
as $$
  insert into public.dose_logs (recipient_id, medication_id, scheduled_at, status)
  select m.recipient_id, m.id, p_scheduled_at, p_status
    from public.medications m
   where m.id = p_medication_id
  on conflict (medication_id, scheduled_at) do update set status = excluded.status;
$$;

revoke execute on function public.mark_dose(uuid, timestamptz, public.dose_status) from public, anon;
grant execute on function public.mark_dose(uuid, timestamptz, public.dose_status) to authenticated;
