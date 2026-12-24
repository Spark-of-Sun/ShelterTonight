-- One admin per organization, one manager per shelter, one shelter per manager.
-- Unique indexes hold the rule; the functions below move people around without breaking it.

-- ---------------------------------------------------------------- sample data: a manager for each listed shelter
insert into public.memberships (org_id, invite_email, display_name, role)
select s.org_id, v.email, v.name, 'manager'
from (values
  (3,  'demo.manager3@example.org', 'Tomas Reyes'),   (4,  'demo.manager4@example.org', 'Hana Mori'),
  (5,  'demo.manager5@example.org', 'Joel Baptiste'), (6,  'demo.manager6@example.org', 'Ruth Adeyemi'),
  (8,  'demo.harbor.manager2@example.org', 'Nadia Haddad'),
  (11, 'demo.eastside.manager2@example.org', 'Owen Clarke'), (12, 'demo.eastside.manager3@example.org', 'Mei Tanaka')
) v(n, email, name)
join public.shelters s on s.is_demo and s.id = ('00000000-0000-4000-8000-' || lpad(v.n::text, 12, '0'))::uuid
on conflict do nothing;

delete from public.assignments a using public.memberships m
 where m.id = a.membership_id and m.invite_email like 'demo.%@example.org';

insert into public.assignments (membership_id, shelter_id)
select m.id, s.id
from (values
  (1, 'demo.manager1'), (2, 'demo.manager2'), (3, 'demo.manager3'), (4, 'demo.manager4'), (5, 'demo.manager5'), (6, 'demo.manager6'),
  (7, 'demo.harbor.manager'), (8, 'demo.harbor.manager2'),
  (10, 'demo.eastside.manager'), (11, 'demo.eastside.manager2'), (12, 'demo.eastside.manager3')
) v(n, who)
join public.shelters s on s.is_demo and s.id = ('00000000-0000-4000-8000-' || lpad(v.n::text, 12, '0'))::uuid
join public.memberships m on m.org_id = s.org_id and m.invite_email = v.who || '@example.org' and m.role = 'manager' and m.active
where not exists (select 1 from public.assignments x where x.shelter_id = s.id)
on conflict do nothing;

-- ---------------------------------------------------------------- existing data: keep the earliest, release the rest
with extra as (
  select id, row_number() over (partition by org_id order by (user_id is null), id) n
  from public.memberships where role = 'admin' and active
)
update public.memberships m set active = false from extra e where e.id = m.id and e.n > 1;

with extra as (
  select id, row_number() over (partition by user_id order by id) n
  from public.memberships where role = 'manager' and active and user_id is not null
)
update public.memberships m set active = false from extra e where e.id = m.id and e.n > 1;

delete from public.assignments a using public.memberships m where m.id = a.membership_id and (not m.active or m.role <> 'manager');
delete from public.assignments a using public.assignments b where a.membership_id = b.membership_id and a.shelter_id > b.shelter_id;
delete from public.assignments a using public.assignments b where a.shelter_id = b.shelter_id and a.membership_id > b.membership_id;

-- ---------------------------------------------------------------- the rule
drop index public.assignments_shelter_idx;
create unique index assignments_one_manager_per_shelter on public.assignments (shelter_id);
create unique index assignments_one_shelter_per_manager on public.assignments (membership_id);
create unique index memberships_one_admin_per_org on public.memberships (org_id) where role = 'admin' and active;
create unique index memberships_one_manager_job_per_person on public.memberships (user_id) where role = 'manager' and active;

-- Only the admin adds shelters now: a manager looks after the one they were given.
drop policy "shelters_propose" on public.shelters;
create policy "shelters_add" on public.shelters for insert to authenticated
  with check (org_id in (select private.my_admin_org_ids()));

-- ---------------------------------------------------------------- functions
-- An invitation that is still waiting counts as a job, so nobody can be hired twice.
-- An admin invites managers. A developer appoints the admin, which replaces the current one.
create or replace function public.invite_member(p_org uuid, p_email text, p_role text, p_name text default null) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare v_email text := lower(btrim(p_email)); v_user text; v_id bigint; v_now public.memberships;
begin
  if not (private.is_org_admin(p_org) or (private.is_developer() and p_role = 'admin')) then
    return jsonb_build_object('result', 'denied');
  end if;
  if p_role not in ('admin', 'manager') or v_email !~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$' then
    return jsonb_build_object('result', 'invalid');
  end if;
  select u.id into v_user from auth."user" u where lower(u.email) = v_email and u."emailVerified";
  select * into v_now from public.memberships m where m.org_id = p_org and lower(m.invite_email) = v_email;

  if p_role = 'manager' then
    if v_now.role = 'admin' and v_now.active then return jsonb_build_object('result', 'is_admin'); end if;
    if exists (select 1 from public.memberships m where (m.user_id = coalesce(v_now.user_id, v_user) or lower(m.invite_email) = v_email)
                and m.role = 'manager' and m.active and m.id is distinct from v_now.id) then
      return jsonb_build_object('result', 'busy');
    end if;
  else
    if exists (select 1 from public.memberships m where m.org_id = p_org and m.role = 'admin' and m.active and m.id is distinct from v_now.id) then
      if not private.is_developer() then return jsonb_build_object('result', 'has_admin'); end if;
      update public.memberships m set active = false
       where m.org_id = p_org and m.role = 'admin' and m.active and m.id is distinct from v_now.id;
    end if;
    delete from public.assignments a where a.membership_id = v_now.id;
  end if;

  insert into public.memberships (org_id, user_id, invite_email, display_name, role, invited_by)
  values (p_org, v_user, v_email, nullif(left(btrim(p_name), 100), ''), p_role, auth.uid())
  on conflict (org_id, lower(invite_email)) do update
     set role = excluded.role, active = true, user_id = coalesce(public.memberships.user_id, excluded.user_id),
         display_name = coalesce(excluded.display_name, public.memberships.display_name)
  returning id into v_id;
  perform private.audit(p_org, 'member.invited', 'membership', v_id::text, jsonb_build_object('email', v_email, 'role', p_role));
  return jsonb_build_object('result', 'ok', 'id', v_id);
end $$;

-- Removing a manager's access also frees their shelter, so someone else can be given it straight away.
create or replace function public.set_member_active(p_membership bigint, p_active boolean) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare m public.memberships;
begin
  select * into m from public.memberships x where x.id = p_membership;
  if m.id is null or not private.is_org_admin(m.org_id) then return jsonb_build_object('result', 'denied'); end if;
  if m.role = 'admin' then
    return jsonb_build_object('result', case when m.active then 'last_admin' else 'has_admin' end);
  end if;
  if p_active and exists (select 1 from public.memberships x where (x.user_id = m.user_id or lower(x.invite_email) = lower(m.invite_email))
                              and x.role = 'manager' and x.active and x.id <> m.id) then
    return jsonb_build_object('result', 'busy');
  end if;
  update public.memberships x set active = p_active where x.id = p_membership;
  if not p_active then delete from public.assignments a where a.membership_id = p_membership; end if;
  perform private.audit(m.org_id, case when p_active then 'member.restored' else 'member.removed' end,
    'membership', m.id::text, jsonb_build_object('email', m.invite_email, 'role', m.role));
  return jsonb_build_object('result', 'ok');
end $$;

-- Giving a manager a shelter replaces that shelter's manager and releases the manager's previous shelter.
create or replace function public.set_assignment(p_membership bigint, p_shelter uuid, p_on boolean) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare m public.memberships; v_org uuid;
begin
  select * into m from public.memberships x where x.id = p_membership;
  select s.org_id into v_org from public.shelters s where s.id = p_shelter for update;
  if m.id is null or v_org is null or m.org_id <> v_org or not private.is_org_admin(v_org) then
    return jsonb_build_object('result', 'denied');
  end if;
  if m.role <> 'manager' or not m.active then return jsonb_build_object('result', 'invalid'); end if;
  if p_on then
    delete from public.assignments a where a.shelter_id = p_shelter or a.membership_id = p_membership;
    insert into public.assignments (membership_id, shelter_id) values (p_membership, p_shelter);
  else
    delete from public.assignments a where a.membership_id = p_membership and a.shelter_id = p_shelter;
  end if;
  perform private.audit(v_org, case when p_on then 'assignment.added' else 'assignment.removed' end,
    'shelter', p_shelter::text, jsonb_build_object('email', m.invite_email));
  return jsonb_build_object('result', 'ok');
end $$;

-- The admin hands the role to one of their managers, and loses it in the same step.
create function public.hand_over_admin(p_membership bigint) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare m public.memberships;
begin
  select * into m from public.memberships x where x.id = p_membership;
  if m.id is null or not private.is_org_admin(m.org_id) then return jsonb_build_object('result', 'denied'); end if;
  if m.role <> 'manager' or not m.active or m.user_id is null then return jsonb_build_object('result', 'invalid'); end if;
  update public.memberships x set active = false where x.org_id = m.org_id and x.role = 'admin' and x.active;
  delete from public.assignments a where a.membership_id = m.id;
  update public.memberships x set role = 'admin' where x.id = m.id;
  perform private.audit(m.org_id, 'admin.handed_over', 'membership', m.id::text, jsonb_build_object('email', m.invite_email));
  return jsonb_build_object('result', 'ok');
end $$;
revoke execute on function public.hand_over_admin(bigint) from public, anon;
grant execute on function public.hand_over_admin(bigint) to authenticated;

-- A person holds one manager job at a time, so only the oldest manager invitation is picked up.
create or replace function public.claim_invites() returns int
language plpgsql volatile security definer set search_path = '' as $$
declare n int; k int := 0;
begin
  if auth.uid() is null or not coalesce((auth.jwt() ->> 'email_verified')::boolean, false) then return 0; end if;
  update public.memberships m set user_id = auth.uid()
   where m.user_id is null and m.role = 'admin' and lower(m.invite_email) = lower(auth.email());
  get diagnostics n = row_count;
  if not exists (select 1 from public.memberships m where m.user_id = auth.uid() and m.role = 'manager' and m.active) then
    update public.memberships m set user_id = auth.uid()
     where m.id = (select min(x.id) from public.memberships x
                    where x.user_id is null and x.role = 'manager' and x.active and lower(x.invite_email) = lower(auth.email()));
    get diagnostics k = row_count;
  end if;
  return n + k;
end $$;
