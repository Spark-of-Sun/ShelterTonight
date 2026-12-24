-- delete removed member
-- An admin can permanently delete a team member whose access was already removed.
-- Their shelter assignments go with them (on delete cascade); the audit log keeps a record.
create or replace function public.delete_member(p_membership bigint) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare m public.memberships;
begin
  select * into m from public.memberships x where x.id = p_membership;
  if m.id is null or not private.is_org_admin(m.org_id) then return jsonb_build_object('result', 'denied'); end if;
  if m.active then return jsonb_build_object('result', 'still_active'); end if;
  delete from public.memberships x where x.id = p_membership;
  perform private.audit(m.org_id, 'member.deleted', 'membership', m.id::text, jsonb_build_object('email', m.invite_email, 'role', m.role));
  return jsonb_build_object('result', 'ok');
end $$;
revoke execute on function public.delete_member(bigint) from public, anon;
grant execute on function public.delete_member(bigint) to authenticated;
