-- report seen and messages
-- 1) Org admins can mark a report as seen. A new visitor report after that makes it new again (seen_at < last_at).
-- 2) Staff messages between people who work together:
--    manager <-> admins of the same organization, admin <-> anyone active in the same organization,
--    admin <-> developers. Managers cannot message developers.

alter table public.reports add column seen_at timestamptz, add column seen_by text;

create or replace function public.set_report_seen(p_report bigint, p_seen boolean) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare v_org uuid;
begin
  select s.org_id into v_org from public.reports r join public.shelters s on s.id = r.shelter_id where r.id = p_report;
  if v_org is null or not private.is_org_admin(v_org) then return jsonb_build_object('result', 'denied'); end if;
  update public.reports set
    seen_at = case when p_seen then now() end,
    seen_by = case when p_seen then (select coalesce(nullif(u.name, ''), u.email) from auth."user" u where u.id = (select auth.uid())) end
  where id = p_report;
  return jsonb_build_object('result', 'ok');
end $$;
revoke execute on function public.set_report_seen(bigint, boolean) from public, anon;
grant execute on function public.set_report_seen(bigint, boolean) to authenticated;

create table public.messages (
  id           bigint generated always as identity primary key,
  sender_id    text not null references auth."user"(id) on delete cascade,
  recipient_id text not null references auth."user"(id) on delete cascade,
  body         text not null check (length(body) between 1 and 2000),
  sent_at      timestamptz not null default now(),
  read_at      timestamptz
);
create index messages_recipient_idx on public.messages (recipient_id, sent_at desc);
create index messages_sender_idx on public.messages (sender_id, sent_at desc);
alter table public.messages enable row level security;
-- No direct grants: everything goes through the functions below.

-- Everyone the signed-in user may message, with a short label of how they are connected.
create or replace function public.message_contacts()
returns table (user_id text, name text, email text, role text, org_name text)
language sql stable security definer set search_path = '' as $$
  with me as (select (select auth.uid()) as id),
  mine as (select m.org_id, m.role from public.memberships m, me where m.user_id = me.id and m.active),
  c as (
    -- same organization: admins see everyone, managers see only admins
    select m.user_id, m.role, m.org_id
    from public.memberships m join mine on mine.org_id = m.org_id
    where m.active and m.user_id is not null and (mine.role = 'admin' or m.role = 'admin')
    union
    -- admins can reach developers
    select d.user_id, 'developer', null::uuid from public.developers d
    where exists (select 1 from mine where mine.role = 'admin')
    union
    -- developers can reach every active admin and other developers
    select m.user_id, m.role, m.org_id from public.memberships m
    where private.is_developer() and m.active and m.role = 'admin' and m.user_id is not null
    union
    select d.user_id, 'developer', null::uuid from public.developers d where private.is_developer()
  )
  select distinct on (c.user_id, c.org_id) c.user_id, coalesce(nullif(u.name, ''), u.email), u.email, c.role, o.legal_name
  from c join auth."user" u on u.id = c.user_id left join public.organizations o on o.id = c.org_id, me
  where c.user_id <> me.id
  order by c.user_id, c.org_id, c.role
$$;
revoke execute on function public.message_contacts() from public, anon;
grant execute on function public.message_contacts() to authenticated;

-- The signed-in user's messages, newest first, with the other person's name.
create or replace function public.my_messages()
returns table (id bigint, other_id text, other_name text, other_email text, mine boolean, body text, sent_at timestamptz, read_at timestamptz)
language sql stable security definer set search_path = '' as $$
  select x.id, o.id, coalesce(nullif(o.name, ''), o.email), o.email, x.sender_id = (select auth.uid()), x.body, x.sent_at, x.read_at
  from public.messages x
  join auth."user" o on o.id = case when x.sender_id = (select auth.uid()) then x.recipient_id else x.sender_id end
  where (select auth.uid()) in (x.sender_id, x.recipient_id)
  order by x.sent_at desc
  limit 500
$$;
revoke execute on function public.my_messages() from public, anon;
grant execute on function public.my_messages() to authenticated;

create or replace function public.send_message(p_to text, p_body text) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare v_body text := left(btrim(coalesce(p_body, '')), 2000);
begin
  if (select auth.uid()) is null then return jsonb_build_object('result', 'denied'); end if;
  if v_body = '' then return jsonb_build_object('result', 'empty'); end if;
  if not exists (select 1 from public.message_contacts() c where c.user_id = p_to) then return jsonb_build_object('result', 'denied'); end if;
  if (select count(*) from public.messages m where m.sender_id = (select auth.uid()) and m.sent_at > now() - interval '1 hour') >= 120
    then return jsonb_build_object('result', 'limited'); end if;
  insert into public.messages (sender_id, recipient_id, body) values ((select auth.uid()), p_to, v_body);
  return jsonb_build_object('result', 'ok');
end $$;
revoke execute on function public.send_message(text, text) from public, anon;
grant execute on function public.send_message(text, text) to authenticated;

create or replace function public.mark_messages_read(p_from text) returns void
language sql volatile security definer set search_path = '' as $$
  update public.messages set read_at = now()
  where recipient_id = (select auth.uid()) and sender_id = p_from and read_at is null
$$;
revoke execute on function public.mark_messages_read(text) from public, anon;
grant execute on function public.mark_messages_read(text) to authenticated;

create or replace function public.unread_messages() returns int
language sql stable security definer set search_path = '' as $$
  select count(*)::int from public.messages where recipient_id = (select auth.uid()) and read_at is null
$$;
revoke execute on function public.unread_messages() from public, anon;
grant execute on function public.unread_messages() to authenticated;
