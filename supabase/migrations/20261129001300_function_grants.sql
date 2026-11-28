-- Fix: functions created after the security migration inherited EXECUTE for PUBLIC/anon.
-- anon may call nothing; trigger functions are callable by no client role.

revoke execute on all functions in schema public from public, anon;

alter default privileges for role postgres in schema public
  revoke execute on functions from public, anon;

revoke execute on function public.log_activity() from authenticated;
revoke execute on function public.handle_new_user() from authenticated;
revoke execute on function public.stamp_changes() from authenticated;
revoke execute on function public.stamp_dose_insert() from authenticated;

grant execute on function public.member_role_of(uuid) to authenticated;
grant execute on function public.is_circle_member(uuid) to authenticated;
grant execute on function public.can_write_care(uuid) to authenticated;
grant execute on function public.is_organizer(uuid) to authenticated;
grant execute on function public.create_care_recipient(text, text) to authenticated;
grant execute on function public.create_invite(uuid, public.member_role, boolean, boolean) to authenticated;
grant execute on function public.revoke_invite(uuid) to authenticated;
grant execute on function public.redeem_invite(text) to authenticated;
grant execute on function public.confirm_extraction(uuid, jsonb) to authenticated;
grant execute on all functions in schema public to service_role;
