-- core schema and access rules
-- ShelterSafe: tables, row level security, and the server functions that enforce roles.
-- Roles: developers (platform staff), org admins, shelter managers, anonymous visitors.
-- Visitors never read tables directly: they call search functions that return only public fields
-- for approved shelters of approved organizations.

create schema if not exists private;

-- ---------------------------------------------------------------- tables

create table public.developers (
  user_id  text primary key references auth."user"(id) on delete cascade,
  added_at timestamptz not null default now()
);

create table public.organizations (
  id             uuid primary key default gen_random_uuid(),
  legal_name     text not null check (length(legal_name) between 2 and 200),
  org_type       text not null check (org_type in ('nonprofit', 'government', 'faith', 'community')),
  website        text check (length(website) <= 300),
  hq_address     text check (length(hq_address) <= 300),
  service_area   text check (length(service_area) <= 300),
  logo_url       text check (length(logo_url) <= 300),
  public_phone   text check (length(public_phone) <= 40),
  public_email   text check (length(public_email) <= 200),
  main_contact   text check (length(main_contact) <= 300),
  backup_contact text check (length(backup_contact) <= 300),
  tax_id         text check (length(tax_id) <= 20),
  proof          text check (length(proof) <= 2000),
  agreed_at      timestamptz,
  status         text not null default 'submitted'
                 check (status in ('submitted', 'checking', 'approved', 'rejected', 'suspended', 'closed')),
  status_reason  text,
  review_notes   text,
  reviewed_by    text,
  reviewed_at    timestamptz,
  is_demo        boolean not null default false,
  created_by     text default auth.uid() references auth."user"(id) on delete set null,
  created_at     timestamptz not null default now()
);
create index organizations_status_idx on public.organizations (status);
create index organizations_created_by_idx on public.organizations (created_by);

create table public.memberships (
  id           bigint generated always as identity primary key,
  org_id       uuid not null references public.organizations(id) on delete cascade,
  user_id      text references auth."user"(id) on delete cascade,
  invite_email text not null check (length(invite_email) <= 200),
  display_name text check (length(display_name) <= 100),
  role         text not null check (role in ('admin', 'manager')),
  active       boolean not null default true,
  invited_by   text,
  created_at   timestamptz not null default now()
);
create unique index memberships_org_email_uq on public.memberships (org_id, lower(invite_email));
create index memberships_user_idx on public.memberships (user_id);

create table public.shelters (
  id              uuid primary key default gen_random_uuid(),
  org_id          uuid not null references public.organizations(id) on delete cascade,
  name            text not null check (length(name) between 2 and 150),
  address         text not null check (length(address) <= 300),
  city            text check (length(city) <= 100),
  state           text not null default 'WA' check (length(state) = 2),
  zip             text check (zip ~ '^[0-9]{5}$'),
  lat             double precision not null check (lat between 17 and 72),
  lng             double precision not null check (lng between -180 and -64),
  timezone        text not null default 'America/Los_Angeles' check (length(timezone) <= 60),
  phone           text check (length(phone) <= 40),
  landmark        text check (length(landmark) <= 200),
  bus_stop        text check (length(bus_stop) <= 200),
  bus_route       text check (length(bus_route) <= 200),
  free_ride       text check (length(free_ride) <= 300),
  directions      text check (length(directions) <= 600),
  serves_men      boolean not null default false,
  serves_women    boolean not null default false,
  serves_families boolean not null default false,
  serves_youth    boolean not null default false,
  serves_veterans boolean not null default false,
  gender_policy   text check (length(gender_policy) <= 300),
  age_limits      text check (length(age_limits) <= 300),
  children_policy text check (length(children_policy) <= 300),
  id_policy       text check (id_policy in ('none', 'id', 'referral', 'id_or_referral')),
  checkout_time   text check (length(checkout_time) <= 60),
  cost            text check (length(cost) <= 120),
  max_stay        text check (length(max_stay) <= 120),
  curfew          text check (length(curfew) <= 120),
  meals           text check (length(meals) <= 200),
  showers         text check (length(showers) <= 120),
  bag_limits      text check (length(bag_limits) <= 200),
  main_rules      text check (length(main_rules) <= 600),
  accepts_pets    boolean,
  pet_policy      text check (length(pet_policy) <= 200),
  wheelchair      boolean,
  languages       text check (length(languages) <= 200),
  what_to_bring   text check (length(what_to_bring) <= 600),
  hours_note      text check (length(hours_note) <= 300),
  approval        text not null default 'proposed' check (approval in ('proposed', 'approved', 'removed')),
  is_demo         boolean not null default false,
  created_by      text default auth.uid(),
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);
create index shelters_org_idx on public.shelters (org_id);
create index shelters_approval_idx on public.shelters (approval);

create table public.assignments (
  membership_id bigint not null references public.memberships(id) on delete cascade,
  shelter_id    uuid not null references public.shelters(id) on delete cascade,
  primary key (membership_id, shelter_id)
);
create index assignments_shelter_idx on public.assignments (shelter_id);

-- Intake hours in the shelter's local time. intake_end < intake_start crosses midnight;
-- intake_start = intake_end means open all day.
create table public.shelter_hours (
  shelter_id   uuid not null references public.shelters(id) on delete cascade,
  day          smallint not null check (day between 0 and 6),   -- 0 = Sunday
  intake_start time not null,
  intake_end   time not null,
  primary key (shelter_id, day)
);

create table public.shelter_status (
  shelter_id      uuid primary key references public.shelters(id) on delete cascade,
  status          text not null default 'open' check (status in ('open', 'closed')),
  reason          text check (length(reason) <= 200),
  updated_at      timestamptz not null default now(),
  updated_by      text,
  updated_by_name text
);

create table public.availability (
  shelter_id      uuid not null references public.shelters(id) on delete cascade,
  grp             text not null check (grp in ('men', 'women', 'families')),
  capacity        int not null check (capacity >= 0),
  free_count      int not null default 0,
  unit            text not null default 'beds' check (unit in ('beds', 'rooms')),
  updated_at      timestamptz,
  updated_by      text,
  updated_by_name text,
  version         int not null default 0,
  primary key (shelter_id, grp),
  check (free_count between 0 and capacity)
);

create table public.availability_log (
  id         bigint generated always as identity primary key,
  shelter_id uuid not null references public.shelters(id) on delete cascade,
  grp        text,
  kind       text not null check (kind in ('count', 'status', 'confirm', 'capacity')),
  old_value  text,
  new_value  text,
  actor      text,
  actor_name text,
  at         timestamptz not null default now()
);
create index availability_log_shelter_idx on public.availability_log (shelter_id, at desc);

create table public.reports (
  id          bigint generated always as identity primary key,
  shelter_id  uuid not null references public.shelters(id) on delete cascade,
  reason      text not null check (reason in ('full', 'closed', 'wrong_address', 'wrong_rules', 'other')),
  note        text check (length(note) <= 500),
  times       int not null default 1,
  first_at    timestamptz not null default now(),
  last_at     timestamptz not null default now(),
  resolved_at timestamptz,
  resolved_by text,
  resolution  text check (length(resolution) <= 300)
);
create index reports_shelter_idx on public.reports (shelter_id, resolved_at);

-- No names, phone numbers or precise coordinates: a 3-digit ZIP prefix or a ~10 km grid cell.
create table public.search_gaps (
  id      bigint generated always as identity primary key,
  area    text not null check (length(area) <= 16),
  grp     text,
  filters text check (length(filters) <= 80),
  at      timestamptz not null default date_trunc('hour', now())
);

create table public.audit_log (
  id          bigint generated always as identity primary key,
  org_id      uuid references public.organizations(id) on delete cascade,
  actor       text,
  action      text not null,
  record_type text,
  record_id   text,
  details     jsonb,
  at          timestamptz not null default now()
);
create index audit_log_org_idx on public.audit_log (org_id, at desc);

-- ---------------------------------------------------------------- helpers (not served by the Data API)

create function private.is_developer() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.developers d where d.user_id = (select auth.uid()))
$$;

create function private.my_org_ids() returns setof uuid
language sql stable security definer set search_path = '' as $$
  select m.org_id from public.memberships m where m.user_id = (select auth.uid()) and m.active
$$;

create function private.my_admin_org_ids() returns setof uuid
language sql stable security definer set search_path = '' as $$
  select m.org_id from public.memberships m
  where m.user_id = (select auth.uid()) and m.active and m.role = 'admin'
$$;

create function private.my_shelter_ids() returns setof uuid
language sql stable security definer set search_path = '' as $$
  select a.shelter_id
  from public.assignments a
  join public.memberships m on m.id = a.membership_id
  join public.shelters s on s.id = a.shelter_id and s.org_id = m.org_id
  where m.user_id = (select auth.uid()) and m.active and m.role = 'manager'
$$;

create function private.is_org_admin(p_org uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select p_org in (select private.my_admin_org_ids())
$$;

create function private.is_assigned(p_shelter uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select p_shelter in (select private.my_shelter_ids())
$$;

create function private.can_view_shelter(p_shelter uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.shelters s
    where s.id = p_shelter
      and (s.org_id in (select private.my_admin_org_ids())
           or s.id in (select private.my_shelter_ids())
           or (s.created_by = (select auth.uid()) and s.org_id in (select private.my_org_ids())))
  )
$$;

create function private.can_edit_shelter(p_shelter uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.shelters s
    where s.id = p_shelter
      and (s.org_id in (select private.my_admin_org_ids()) or s.id in (select private.my_shelter_ids()))
  )
$$;

create function private.actor_name() returns text
language sql stable security definer set search_path = '' as $$
  select coalesce(nullif(auth.jwt() ->> 'name', ''), auth.email(), 'unknown')
$$;

create function private.audit(p_org uuid, p_action text, p_type text, p_id text, p_details jsonb)
returns void language sql volatile security definer set search_path = '' as $$
  insert into public.audit_log (org_id, actor, action, record_type, record_id, details)
  values (p_org, coalesce(auth.uid(), 'system'), p_action, p_type, p_id, p_details)
$$;

-- Intake state in the shelter's local time, including windows that cross midnight.
create function private.intake(p_shelter uuid, p_tz text,
  out has_hours boolean, out open_now boolean, out closing_soon boolean,
  out today_start time, out today_end time)
language plpgsql stable security definer set search_path = '' as $$
declare
  ts timestamp := now() at time zone p_tz;
  d int := extract(dow from ts)::int;
  tm time := ts::time;
  s time; e time; mins_left numeric;
begin
  has_hours := exists (select 1 from public.shelter_hours h where h.shelter_id = p_shelter);
  open_now := false;
  select h.intake_start, h.intake_end into today_start, today_end
    from public.shelter_hours h where h.shelter_id = p_shelter and h.day = d;
  if today_start is not null then
    if today_start = today_end then
      open_now := true;
    elsif today_start < today_end then
      if tm >= today_start and tm < today_end then
        open_now := true; mins_left := extract(epoch from (today_end - tm)) / 60;
      end if;
    elsif tm >= today_start then
      open_now := true;
      mins_left := (extract(epoch from ('24:00'::time - tm)) + extract(epoch from today_end)) / 60;
    end if;
  end if;
  if not open_now then
    select h.intake_start, h.intake_end into s, e
      from public.shelter_hours h where h.shelter_id = p_shelter and h.day = (d + 6) % 7;
    if s is not null and s > e and tm < e then
      open_now := true; mins_left := extract(epoch from (e - tm)) / 60;
    end if;
  end if;
  closing_soon := open_now and mins_left is not null and mins_left <= 60;
end $$;

-- ---------------------------------------------------------------- triggers

-- Inserts and edits through the Data API: only an org admin may change the address, map point,
-- groups served or approval. Proposed locations always start hidden.
create function private.shelters_guard() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then return new; end if;   -- migrations and seed data
  if tg_op = 'INSERT' then
    new.approval := 'proposed';
    new.created_by := auth.uid();
    new.is_demo := false;
    return new;
  end if;
  new.org_id := old.org_id;
  new.created_by := old.created_by;
  new.is_demo := old.is_demo;
  new.updated_at := now();
  if (new.address, new.city, new.state, new.zip, new.lat, new.lng, new.approval,
      new.serves_men, new.serves_women, new.serves_families, new.serves_youth, new.serves_veterans)
     is distinct from
     (old.address, old.city, old.state, old.zip, old.lat, old.lng, old.approval,
      old.serves_men, old.serves_women, old.serves_families, old.serves_youth, old.serves_veterans)
     and not private.is_org_admin(old.org_id) then
    raise exception 'Only an organization admin can change the address, groups served or approval.'
      using errcode = '42501';
  end if;
  return new;
end $$;

create trigger shelters_guard before insert or update on public.shelters
  for each row execute function private.shelters_guard();

create function private.shelters_after() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_member bigint;
begin
  if tg_op = 'INSERT' then
    insert into public.shelter_status (shelter_id) values (new.id) on conflict do nothing;
    if auth.uid() is not null then
      select m.id into v_member from public.memberships m
        where m.org_id = new.org_id and m.user_id = auth.uid() and m.active and m.role = 'manager';
      if v_member is not null then
        insert into public.assignments (membership_id, shelter_id) values (v_member, new.id) on conflict do nothing;
      end if;
      perform private.audit(new.org_id, 'location.proposed', 'shelter', new.id::text, jsonb_build_object('name', new.name));
    end if;
  elsif auth.uid() is not null then
    perform private.audit(new.org_id,
      case when new.approval is distinct from old.approval then 'location.' || new.approval else 'location.edited' end,
      'shelter', new.id::text,
      (select jsonb_object_agg(n.key, n.value) from jsonb_each(to_jsonb(new)) n
        where n.key not in ('updated_at') and n.value is distinct from (to_jsonb(old) -> n.key)));
  end if;
  return null;
end $$;

create trigger shelters_after after insert or update on public.shelters
  for each row execute function private.shelters_after();

create function private.organizations_after() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is not null then
    perform private.audit(new.id, case when tg_op = 'INSERT' then 'org.applied' else 'org.edited' end,
      'organization', new.id::text, jsonb_build_object('legal_name', new.legal_name, 'status', new.status));
  end if;
  return null;
end $$;

create trigger organizations_after after insert or update on public.organizations
  for each row execute function private.organizations_after();

-- ---------------------------------------------------------------- row level security

alter table public.developers enable row level security;
alter table public.organizations enable row level security;
alter table public.memberships enable row level security;
alter table public.shelters enable row level security;
alter table public.assignments enable row level security;
alter table public.shelter_hours enable row level security;
alter table public.shelter_status enable row level security;
alter table public.availability enable row level security;
alter table public.availability_log enable row level security;
alter table public.reports enable row level security;
alter table public.search_gaps enable row level security;
alter table public.audit_log enable row level security;

create policy "developers_self" on public.developers for select to authenticated
  using (user_id = (select auth.uid()));

create policy "orgs_select" on public.organizations for select to authenticated
  using (id in (select private.my_org_ids()) or created_by = (select auth.uid()) or (select private.is_developer()));
create policy "orgs_apply" on public.organizations for insert to authenticated
  with check (created_by = (select auth.uid()) and status = 'submitted' and not is_demo);
create policy "orgs_admin_update" on public.organizations for update to authenticated
  using (id in (select private.my_admin_org_ids())) with check (id in (select private.my_admin_org_ids()));

create policy "memberships_select" on public.memberships for select to authenticated
  using (user_id = (select auth.uid()) or org_id in (select private.my_admin_org_ids()) or (select private.is_developer()));

create policy "shelters_select" on public.shelters for select to authenticated
  using (org_id in (select private.my_admin_org_ids())
         or id in (select private.my_shelter_ids())
         or (created_by = (select auth.uid()) and org_id in (select private.my_org_ids()))
         or (select private.is_developer()));
create policy "shelters_propose" on public.shelters for insert to authenticated
  with check (org_id in (select private.my_org_ids()));
create policy "shelters_update" on public.shelters for update to authenticated
  using (org_id in (select private.my_admin_org_ids()) or id in (select private.my_shelter_ids()))
  with check (org_id in (select private.my_admin_org_ids()) or id in (select private.my_shelter_ids()));

create policy "assignments_select" on public.assignments for select to authenticated
  using (membership_id in (select m.id from public.memberships m where m.user_id = (select auth.uid()))
         or shelter_id in (select s.id from public.shelters s where s.org_id in (select private.my_admin_org_ids())));

create policy "hours_select" on public.shelter_hours for select to authenticated using (private.can_view_shelter(shelter_id));
create policy "hours_insert" on public.shelter_hours for insert to authenticated with check (private.can_edit_shelter(shelter_id));
create policy "hours_update" on public.shelter_hours for update to authenticated
  using (private.can_edit_shelter(shelter_id)) with check (private.can_edit_shelter(shelter_id));
create policy "hours_delete" on public.shelter_hours for delete to authenticated using (private.can_edit_shelter(shelter_id));

create policy "status_select" on public.shelter_status for select to authenticated using (private.can_view_shelter(shelter_id));
create policy "availability_select" on public.availability for select to authenticated using (private.can_view_shelter(shelter_id));
create policy "availability_log_select" on public.availability_log for select to authenticated using (private.can_view_shelter(shelter_id));
create policy "reports_select" on public.reports for select to authenticated using (private.can_view_shelter(shelter_id));
create policy "search_gaps_dev" on public.search_gaps for select to authenticated using ((select private.is_developer()));
create policy "audit_select" on public.audit_log for select to authenticated
  using (org_id in (select private.my_admin_org_ids()) or (select private.is_developer()));

-- Grants. Bed counts, status, reports and memberships have no write grant: only the functions below change them.
grant usage on schema private to authenticated;
grant select on public.developers, public.organizations, public.memberships, public.shelters, public.assignments,
  public.shelter_hours, public.shelter_status, public.availability, public.availability_log, public.reports,
  public.search_gaps, public.audit_log to authenticated;
grant insert (legal_name, org_type, website, hq_address, service_area, logo_url, public_phone, public_email,
  main_contact, backup_contact, tax_id, proof, agreed_at) on public.organizations to authenticated;
grant update (website, hq_address, service_area, logo_url, public_phone, public_email, main_contact, backup_contact)
  on public.organizations to authenticated;
grant insert (org_id, name, address, city, state, zip, lat, lng, timezone, phone, landmark, bus_stop, bus_route, free_ride,
  directions, serves_men, serves_women, serves_families, serves_youth, serves_veterans, gender_policy, age_limits,
  children_policy, id_policy, checkout_time, cost, max_stay, curfew, meals, showers, bag_limits, main_rules,
  accepts_pets, pet_policy, wheelchair, languages, what_to_bring, hours_note) on public.shelters to authenticated;
grant update (name, address, city, state, zip, lat, lng, timezone, phone, landmark, bus_stop, bus_route, free_ride,
  directions, serves_men, serves_women, serves_families, serves_youth, serves_veterans, gender_policy, age_limits,
  children_policy, id_policy, checkout_time, cost, max_stay, curfew, meals, showers, bag_limits, main_rules,
  accepts_pets, pet_policy, wheelchair, languages, what_to_bring, hours_note, approval) on public.shelters to authenticated;
grant select, insert, update, delete on public.shelter_hours to authenticated;

-- ---------------------------------------------------------------- public functions (anonymous visitors)

create function public.search_shelters(
  p_lat double precision, p_lng double precision, p_group text,
  p_open_now boolean default false, p_no_id boolean default false, p_pets boolean default false,
  p_wheelchair boolean default false, p_youth boolean default false, p_veterans boolean default false,
  p_limit int default 20)
returns table (
  id uuid, name text, org_name text, address text, city text, phone text, landmark text, bus_stop text,
  bus_route text, directions text, lat double precision, lng double precision, distance_mi double precision,
  free_count int, capacity int, unit text, updated_at timestamptz, status text, closed_reason text,
  has_hours boolean, open_now boolean, closing_soon boolean, today_start time, today_end time,
  id_policy text, accepts_pets boolean, wheelchair boolean, is_demo boolean, timezone text)
language sql stable security definer set search_path = '' as $$
  select s.id, s.name, o.legal_name, s.address, s.city, s.phone, s.landmark, s.bus_stop, s.bus_route, s.directions,
    s.lat, s.lng,
    3958.8 * 2 * asin(sqrt(power(sin(radians(s.lat - p_lat) / 2), 2)
      + cos(radians(p_lat)) * cos(radians(s.lat)) * power(sin(radians(s.lng - p_lng) / 2), 2))),
    a.free_count, a.capacity, a.unit, a.updated_at, coalesce(st.status, 'open'), st.reason,
    i.has_hours, i.open_now, i.closing_soon, i.today_start, i.today_end,
    s.id_policy, s.accepts_pets, s.wheelchair, (s.is_demo or o.is_demo), s.timezone
  from public.shelters s
  join public.organizations o on o.id = s.org_id and o.status = 'approved'
  left join public.availability a on a.shelter_id = s.id and a.grp = p_group
  left join public.shelter_status st on st.shelter_id = s.id
  cross join lateral private.intake(s.id, s.timezone) i
  where s.approval = 'approved'
    and case p_group when 'men' then s.serves_men when 'women' then s.serves_women
                     when 'families' then s.serves_families else false end
    and (not p_open_now or (i.open_now and coalesce(st.status, 'open') = 'open'))
    and (not p_no_id or s.id_policy = 'none')
    and (not p_pets or s.accepts_pets is true)
    and (not p_wheelchair or s.wheelchair is true)
    and (not p_youth or s.serves_youth)
    and (not p_veterans or s.serves_veterans)
  order by 13
  limit least(greatest(coalesce(p_limit, 20), 1), 50)
$$;

create function public.shelter_public(p_id uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'shelter', to_jsonb(s) - 'created_by' - 'approval',
    'org', jsonb_build_object('name', o.legal_name, 'phone', o.public_phone, 'website', o.website, 'is_demo', o.is_demo),
    'status', (select jsonb_build_object('status', st.status, 'reason', st.reason, 'updated_at', st.updated_at)
               from public.shelter_status st where st.shelter_id = s.id),
    'availability', coalesce((select jsonb_agg(jsonb_build_object('grp', a.grp, 'free_count', a.free_count,
                      'capacity', a.capacity, 'unit', a.unit, 'updated_at', a.updated_at) order by a.grp)
                    from public.availability a where a.shelter_id = s.id), '[]'::jsonb),
    'hours', coalesce((select jsonb_agg(jsonb_build_object('day', h.day, 'start', h.intake_start, 'end', h.intake_end) order by h.day)
               from public.shelter_hours h where h.shelter_id = s.id), '[]'::jsonb),
    'intake', (select to_jsonb(i) from private.intake(s.id, s.timezone) i))
  from public.shelters s
  join public.organizations o on o.id = s.org_id and o.status = 'approved'
  where s.id = p_id and s.approval = 'approved'
$$;

-- Where a poster's shelter is (even if it has left the platform), so results can start there.
create function public.shelter_point(p_id uuid)
returns table (lat double precision, lng double precision, serves_men boolean, serves_women boolean,
               serves_families boolean, listed boolean)
language sql stable security definer set search_path = '' as $$
  select s.lat, s.lng, s.serves_men, s.serves_women, s.serves_families,
         (s.approval = 'approved' and o.status = 'approved')
  from public.shelters s join public.organizations o on o.id = s.org_id
  where s.id = p_id
$$;

create function public.submit_report(p_shelter uuid, p_reason text, p_note text default null) returns text
language plpgsql volatile security definer set search_path = '' as $$
declare v_recent int; v_id bigint;
begin
  if p_reason is null or p_reason not in ('full', 'closed', 'wrong_address', 'wrong_rules', 'other') then
    return 'invalid';
  end if;
  if not exists (select 1 from public.shelters s join public.organizations o on o.id = s.org_id
                 where s.id = p_shelter and s.approval = 'approved' and o.status = 'approved') then
    return 'not_found';
  end if;
  select coalesce(sum(r.times), 0) into v_recent from public.reports r
    where r.shelter_id = p_shelter and r.last_at > now() - interval '1 hour';
  if v_recent >= 30 then return 'limited'; end if;
  update public.reports r set times = r.times + 1, last_at = now(),
         note = coalesce(r.note, nullif(left(btrim(p_note), 500), ''))
   where r.shelter_id = p_shelter and r.reason = p_reason and r.resolved_at is null
   returning r.id into v_id;
  if v_id is null then
    insert into public.reports (shelter_id, reason, note) values (p_shelter, p_reason, nullif(left(btrim(p_note), 500), ''));
  end if;
  return 'ok';
end $$;

create function public.log_search_gap(p_area text, p_grp text, p_filters text) returns void
language sql volatile security definer set search_path = '' as $$
  insert into public.search_gaps (area, grp, filters)
  select left(p_area, 16), case when p_grp in ('men', 'women', 'families') then p_grp end, left(p_filters, 80)
  where (select count(*) from public.search_gaps g where g.at >= date_trunc('hour', now())) < 2000
$$;

-- ---------------------------------------------------------------- manager functions

create function public.set_availability(p_shelter uuid, p_grp text, p_new int, p_expected int, p_force boolean default false)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare r public.availability; v_name text := private.actor_name();
begin
  if not private.is_assigned(p_shelter) then return jsonb_build_object('result', 'denied'); end if;
  select * into r from public.availability a where a.shelter_id = p_shelter and a.grp = p_grp for update;
  if not found then return jsonb_build_object('result', 'invalid', 'message', 'no_capacity'); end if;
  if not coalesce(p_force, false) and r.version <> p_expected then
    return jsonb_build_object('result', 'conflict', 'free_count', r.free_count, 'version', r.version,
      'updated_at', r.updated_at, 'updated_by_name', r.updated_by_name);
  end if;
  if p_new is null or p_new < 0 or p_new > r.capacity then
    return jsonb_build_object('result', 'invalid', 'message', 'out_of_range', 'capacity', r.capacity,
      'free_count', r.free_count, 'version', r.version);
  end if;
  update public.availability a set free_count = p_new, updated_at = now(), updated_by = auth.uid(),
         updated_by_name = v_name, version = a.version + 1
   where a.shelter_id = p_shelter and a.grp = p_grp;
  insert into public.availability_log (shelter_id, grp, kind, old_value, new_value, actor, actor_name)
  values (p_shelter, p_grp, 'count', r.free_count::text, p_new::text, auth.uid(), v_name);
  return jsonb_build_object('result', 'ok', 'previous', r.free_count, 'free_count', p_new, 'version', r.version + 1);
end $$;

create function public.confirm_no_change(p_shelter uuid) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare v_name text := private.actor_name();
begin
  if not private.is_assigned(p_shelter) then return jsonb_build_object('result', 'denied'); end if;
  update public.availability a set updated_at = now(), updated_by = auth.uid(), updated_by_name = v_name,
         version = a.version + 1 where a.shelter_id = p_shelter;
  update public.shelter_status st set updated_at = now(), updated_by = auth.uid(), updated_by_name = v_name
   where st.shelter_id = p_shelter;
  insert into public.availability_log (shelter_id, kind, actor, actor_name) values (p_shelter, 'confirm', auth.uid(), v_name);
  return jsonb_build_object('result', 'ok');
end $$;

create function public.set_shelter_status(p_shelter uuid, p_status text, p_reason text default null) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare v_old text; v_name text := private.actor_name();
begin
  if not private.is_assigned(p_shelter) then return jsonb_build_object('result', 'denied'); end if;
  if p_status not in ('open', 'closed') then return jsonb_build_object('result', 'invalid'); end if;
  select st.status into v_old from public.shelter_status st where st.shelter_id = p_shelter;
  insert into public.shelter_status (shelter_id, status, reason, updated_at, updated_by, updated_by_name)
  values (p_shelter, p_status, case when p_status = 'closed' then nullif(left(btrim(p_reason), 200), '') end,
          now(), auth.uid(), v_name)
  on conflict (shelter_id) do update set status = excluded.status, reason = excluded.reason,
     updated_at = excluded.updated_at, updated_by = excluded.updated_by, updated_by_name = excluded.updated_by_name;
  insert into public.availability_log (shelter_id, kind, old_value, new_value, actor, actor_name)
  values (p_shelter, 'status', v_old, p_status, auth.uid(), v_name);
  return jsonb_build_object('result', 'ok');
end $$;

create function public.resolve_report(p_report bigint, p_resolution text) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare v_shelter uuid;
begin
  select r.shelter_id into v_shelter from public.reports r where r.id = p_report;
  if v_shelter is null or not private.is_assigned(v_shelter) then return jsonb_build_object('result', 'denied'); end if;
  update public.reports r set resolved_at = now(), resolved_by = private.actor_name(),
         resolution = left(coalesce(nullif(btrim(p_resolution), ''), 'Checked'), 300)
   where r.id = p_report and r.resolved_at is null;
  return jsonb_build_object('result', 'ok');
end $$;

-- ---------------------------------------------------------------- admin functions

create function public.set_capacity(p_shelter uuid, p_grp text, p_capacity int, p_unit text default 'beds') returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare v_org uuid; v_old int;
begin
  select s.org_id into v_org from public.shelters s where s.id = p_shelter;
  if v_org is null or not private.is_org_admin(v_org) then return jsonb_build_object('result', 'denied'); end if;
  if p_grp not in ('men', 'women', 'families') or p_unit not in ('beds', 'rooms') then
    return jsonb_build_object('result', 'invalid');
  end if;
  select a.capacity into v_old from public.availability a where a.shelter_id = p_shelter and a.grp = p_grp;
  if p_capacity is null then
    delete from public.availability a where a.shelter_id = p_shelter and a.grp = p_grp;
  elsif p_capacity < 0 or p_capacity > 2000 then
    return jsonb_build_object('result', 'invalid');
  else
    insert into public.availability (shelter_id, grp, capacity, unit, free_count)
    values (p_shelter, p_grp, p_capacity, p_unit, 0)
    on conflict (shelter_id, grp) do update set capacity = excluded.capacity, unit = excluded.unit,
       free_count = least(public.availability.free_count, excluded.capacity),
       version = public.availability.version + 1;
  end if;
  insert into public.availability_log (shelter_id, grp, kind, old_value, new_value, actor, actor_name)
  values (p_shelter, p_grp, 'capacity', v_old::text, p_capacity::text, auth.uid(), private.actor_name());
  perform private.audit(v_org, 'capacity.set', 'shelter', p_shelter::text,
    jsonb_build_object('grp', p_grp, 'capacity', p_capacity, 'unit', p_unit));
  return jsonb_build_object('result', 'ok');
end $$;

-- Admins invite managers or admins; a developer may appoint an organization's admin.
create function public.invite_member(p_org uuid, p_email text, p_role text, p_name text default null) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare v_email text := lower(btrim(p_email)); v_user text; v_id bigint;
begin
  if not (private.is_org_admin(p_org) or (private.is_developer() and p_role = 'admin')) then
    return jsonb_build_object('result', 'denied');
  end if;
  if p_role not in ('admin', 'manager') or v_email !~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$' then
    return jsonb_build_object('result', 'invalid');
  end if;
  select u.id into v_user from auth."user" u where lower(u.email) = v_email and u."emailVerified";
  insert into public.memberships (org_id, user_id, invite_email, display_name, role, invited_by)
  values (p_org, v_user, v_email, nullif(left(btrim(p_name), 100), ''), p_role, auth.uid())
  on conflict (org_id, lower(invite_email)) do update
     set role = excluded.role, active = true, user_id = coalesce(public.memberships.user_id, excluded.user_id),
         display_name = coalesce(excluded.display_name, public.memberships.display_name)
  returning id into v_id;
  perform private.audit(p_org, 'member.invited', 'membership', v_id::text, jsonb_build_object('email', v_email, 'role', p_role));
  return jsonb_build_object('result', 'ok', 'id', v_id);
end $$;

create function public.set_member_active(p_membership bigint, p_active boolean) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare m public.memberships;
begin
  select * into m from public.memberships x where x.id = p_membership;
  if m.id is null or not private.is_org_admin(m.org_id) then return jsonb_build_object('result', 'denied'); end if;
  if not p_active and m.role = 'admin' and m.active and not exists (
      select 1 from public.memberships x where x.org_id = m.org_id and x.role = 'admin' and x.active and x.id <> m.id) then
    return jsonb_build_object('result', 'last_admin');
  end if;
  update public.memberships x set active = p_active where x.id = p_membership;
  perform private.audit(m.org_id, case when p_active then 'member.restored' else 'member.removed' end,
    'membership', m.id::text, jsonb_build_object('email', m.invite_email, 'role', m.role));
  return jsonb_build_object('result', 'ok');
end $$;

create function public.set_assignment(p_membership bigint, p_shelter uuid, p_on boolean) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare m public.memberships; v_org uuid;
begin
  select * into m from public.memberships x where x.id = p_membership;
  select s.org_id into v_org from public.shelters s where s.id = p_shelter;
  if m.id is null or v_org is null or m.org_id <> v_org or not private.is_org_admin(v_org) then
    return jsonb_build_object('result', 'denied');
  end if;
  if m.role <> 'manager' then return jsonb_build_object('result', 'invalid'); end if;
  if p_on then
    insert into public.assignments (membership_id, shelter_id) values (p_membership, p_shelter) on conflict do nothing;
  else
    delete from public.assignments a where a.membership_id = p_membership and a.shelter_id = p_shelter;
  end if;
  perform private.audit(v_org, case when p_on then 'assignment.added' else 'assignment.removed' end,
    'shelter', p_shelter::text, jsonb_build_object('email', m.invite_email));
  return jsonb_build_object('result', 'ok');
end $$;

-- A signed-in user with a verified email picks up invitations sent to that address.
create function public.claim_invites() returns int
language plpgsql volatile security definer set search_path = '' as $$
declare n int;
begin
  if auth.uid() is null or not coalesce((auth.jwt() ->> 'email_verified')::boolean, false) then return 0; end if;
  update public.memberships m set user_id = auth.uid()
   where m.user_id is null and lower(m.invite_email) = lower(auth.email());
  get diagnostics n = row_count;
  return n;
end $$;

-- ---------------------------------------------------------------- developer functions

create function public.dev_set_org_status(p_org uuid, p_status text, p_reason text default null, p_notes text default null)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare o public.organizations; v_email text;
begin
  if not private.is_developer() then return jsonb_build_object('result', 'denied'); end if;
  if p_status not in ('checking', 'approved', 'rejected', 'suspended', 'closed') then
    return jsonb_build_object('result', 'invalid');
  end if;
  if p_status in ('rejected', 'suspended') and nullif(btrim(p_reason), '') is null then
    return jsonb_build_object('result', 'reason_required');
  end if;
  select * into o from public.organizations x where x.id = p_org;
  if o.id is null then return jsonb_build_object('result', 'not_found'); end if;
  update public.organizations x set status = p_status,
         status_reason = nullif(left(btrim(p_reason), 500), ''),
         reviewed_by = auth.uid(), reviewed_at = now(),
         review_notes = concat_ws(E'\n', x.review_notes,
           case when nullif(btrim(p_notes), '') is not null
                then to_char(now(), 'YYYY-MM-DD HH24:MI') || ' ' || private.actor_name() || ': ' || left(btrim(p_notes), 1000) end)
   where x.id = p_org;
  -- On approval, the applicant becomes the first admin unless one already exists.
  if p_status = 'approved' and o.created_by is not null and not exists (
      select 1 from public.memberships m where m.org_id = p_org and m.role = 'admin' and m.active) then
    select u.email into v_email from auth."user" u where u.id = o.created_by;
    insert into public.memberships (org_id, user_id, invite_email, role, invited_by)
    values (p_org, o.created_by, lower(v_email), 'admin', auth.uid())
    on conflict (org_id, lower(invite_email)) do update set role = 'admin', active = true;
  end if;
  perform private.audit(p_org, 'org.' || p_status, 'organization', p_org::text,
    jsonb_build_object('reason', p_reason, 'notes', p_notes));
  return jsonb_build_object('result', 'ok');
end $$;

-- Demo data only: restage update times so the freshness labels can be shown at any time.
create function public.dev_refresh_demo() returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare n int;
begin
  if not private.is_developer() then return jsonb_build_object('result', 'denied'); end if;
  with d as (
    select a.shelter_id, a.grp, row_number() over (order by a.shelter_id, a.grp) as rn
    from public.availability a join public.shelters s on s.id = a.shelter_id where s.is_demo)
  update public.availability a
     set updated_at = now() - case (d.rn % 5) when 0 then interval '20 minutes' when 1 then interval '55 minutes'
                                              when 2 then interval '4 hours' when 3 then interval '90 minutes'
                                              else interval '15 hours' end,
         updated_by_name = 'Demo manager', version = a.version + 1
    from d where a.shelter_id = d.shelter_id and a.grp = d.grp;
  get diagnostics n = row_count;
  perform private.audit(null, 'demo.refreshed', 'availability', null, jsonb_build_object('rows', n));
  return jsonb_build_object('result', 'ok', 'rows', n);
end $$;

-- ---------------------------------------------------------------- function privileges

revoke execute on all functions in schema public from public;
revoke execute on all functions in schema private from public;
grant execute on all functions in schema private to authenticated;

grant execute on function public.search_shelters(double precision, double precision, text, boolean, boolean, boolean, boolean, boolean, boolean, int) to anon, authenticated;
grant execute on function public.shelter_public(uuid) to anon, authenticated;
grant execute on function public.shelter_point(uuid) to anon, authenticated;
grant execute on function public.submit_report(uuid, text, text) to anon, authenticated;
grant execute on function public.log_search_gap(text, text, text) to anon, authenticated;

grant execute on function public.set_availability(uuid, text, int, int, boolean) to authenticated;
grant execute on function public.confirm_no_change(uuid) to authenticated;
grant execute on function public.set_shelter_status(uuid, text, text) to authenticated;
grant execute on function public.resolve_report(bigint, text) to authenticated;
grant execute on function public.set_capacity(uuid, text, int, text) to authenticated;
grant execute on function public.invite_member(uuid, text, text, text) to authenticated;
grant execute on function public.set_member_active(bigint, boolean) to authenticated;
grant execute on function public.set_assignment(bigint, uuid, boolean) to authenticated;
grant execute on function public.claim_invites() to authenticated;
grant execute on function public.dev_set_org_status(uuid, text, text, text) to authenticated;
grant execute on function public.dev_refresh_demo() to authenticated;
