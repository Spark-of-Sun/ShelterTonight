-- API accounts
-- API keys belong to API accounts only: a normal sign-up with no role in any organization. Managers, admins,
-- ShelterSafe developers and people waiting for their organization to be approved cannot hold keys.
create function private.is_staff_account(p_user text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.memberships m where m.user_id = p_user and m.active)
      or exists (select 1 from public.developers d where d.user_id = p_user)
      or exists (select 1 from public.organizations o where o.created_by = p_user and o.status in ('submitted', 'checking'))
$$;
revoke execute on function private.is_staff_account(text) from public;

-- Lets the site show the right menu. The functions below enforce the rule.
create function public.is_api_account() returns boolean
language sql stable security definer set search_path = '' as $$
  select (select auth.uid()) is not null and not private.is_staff_account((select auth.uid()))
$$;
revoke execute on function public.is_api_account() from public, anon;
grant execute on function public.is_api_account() to authenticated;

create or replace function public.create_api_key(p_name text, p_hash text, p_prefix text) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
begin
  if not public.is_api_account() then return jsonb_build_object('result', 'denied'); end if;
  if (select count(*) from public.api_keys k where k.user_id = (select auth.uid()) and k.revoked_at is null) >= 5 then
    return jsonb_build_object('result', 'too_many');
  end if;
  insert into public.api_keys (user_id, name, prefix, key_hash)
  values ((select auth.uid()), left(btrim(coalesce(nullif(p_name, ''), 'My app')), 80), left(p_prefix, 20), lower(p_hash));
  return jsonb_build_object('result', 'ok');
end $$;

-- A key stops working as soon as its owner gets a staff role.
create or replace function public.api_key_check(p_hash text) returns bigint
language sql stable security definer set search_path = '' as $$
  select k.id from public.api_keys k
   where k.key_hash = lower(p_hash) and k.revoked_at is null and not private.is_staff_account(k.user_id)
$$;

-- Keys that staff accounts already made are revoked.
update public.api_keys k set revoked_at = now() where k.revoked_at is null and private.is_staff_account(k.user_id);
