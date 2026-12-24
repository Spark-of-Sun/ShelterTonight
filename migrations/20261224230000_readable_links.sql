-- Readable shelter links: /s/pine-street-night-shelter instead of a long id.
-- The short name is made once, from the shelter's name, and never changes, so printed posters keep working after a rename.
-- Links with the old id still open.
alter table public.shelters add column slug text;

create function private.shelters_slug() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_base text; v_try text; n int := 1;
begin
  v_base := lower(translate(new.name, 'áàâäãéèêëíìîïóòôöõúùûüñçÁÀÂÄÃÉÈÊËÍÌÎÏÓÒÔÖÕÚÙÛÜÑÇ', 'aaaaaeeeeiiiiooooouuuuncAAAAAEEEEIIIIOOOOOUUUUNC'));
  v_base := regexp_replace(v_base, '[''’`.]', '', 'g');
  v_base := btrim(left(btrim(regexp_replace(v_base, '[^a-z0-9]+', '-', 'g'), '-'), 60), '-');
  if v_base = '' then v_base := 'shelter'; end if;
  perform pg_advisory_xact_lock(hashtext('shelter-slug'));
  v_try := v_base;
  while exists (select 1 from public.shelters s where s.slug = v_try and s.id <> new.id) loop
    n := n + 1; v_try := v_base || '-' || n;
  end loop;
  new.slug := v_try;
  return new;
end $$;
revoke execute on function private.shelters_slug() from public;
create trigger shelters_slug before insert on public.shelters for each row execute function private.shelters_slug();

-- Existing shelters, one at a time so that equal names get different links.
do $$
declare r record; v_base text; v_try text; n int;
begin
  for r in select id, name from public.shelters order by created_at, id loop
    v_base := btrim(left(btrim(regexp_replace(regexp_replace(lower(r.name), '[''’`.]', '', 'g'), '[^a-z0-9]+', '-', 'g'), '-'), 60), '-');
    if v_base = '' then v_base := 'shelter'; end if;
    v_try := v_base; n := 1;
    while exists (select 1 from public.shelters s where s.slug = v_try) loop n := n + 1; v_try := v_base || '-' || n; end loop;
    update public.shelters set slug = v_try where id = r.id;
  end loop;
end $$;
alter table public.shelters alter column slug set not null, add constraint shelters_slug_key unique (slug);

-- A link holds the short name or, on older posters, the id.
create function private.shelter_ref(p_ref text) returns uuid
language sql stable security definer set search_path = '' as $$
  select s.id from public.shelters s where s.slug = lower(p_ref)
  union all
  select s.id from public.shelters s where s.id::text = lower(p_ref)
  limit 1
$$;
revoke execute on function private.shelter_ref(text) from public;

drop function public.shelter_public(uuid);
create function public.shelter_public(p_id text) returns jsonb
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
  where s.id = private.shelter_ref(p_id) and s.approval = 'approved'
$$;
drop function public.shelter_point(uuid);
create function public.shelter_point(p_id text)
returns table (lat double precision, lng double precision, serves_men boolean, serves_women boolean,
               serves_families boolean, listed boolean, is_demo boolean)
language sql stable security definer set search_path = '' as $$
  select s.lat, s.lng, s.serves_men, s.serves_women, s.serves_families,
         (s.approval = 'approved' and o.status = 'approved'), (s.is_demo or o.is_demo)
  from public.shelters s join public.organizations o on o.id = s.org_id
  where s.id = private.shelter_ref(p_id)
$$;
drop function public.submit_report(uuid, text, text);
create function public.submit_report(p_shelter text, p_reason text, p_note text default null) returns text
language plpgsql volatile security definer set search_path = '' as $$
declare v_shelter uuid := private.shelter_ref(p_shelter); v_recent int; v_id bigint;
begin
  if p_reason is null or p_reason not in ('full', 'closed', 'wrong_address', 'wrong_rules', 'other') then
    return 'invalid';
  end if;
  if not exists (select 1 from public.shelters s join public.organizations o on o.id = s.org_id
                 where s.id = v_shelter and s.approval = 'approved' and o.status = 'approved') then
    return 'not_found';
  end if;
  select coalesce(sum(r.times), 0) into v_recent from public.reports r
    where r.shelter_id = v_shelter and r.last_at > now() - interval '1 hour';
  if v_recent >= 30 then return 'limited'; end if;
  update public.reports r set times = r.times + 1, last_at = now(),
         note = coalesce(r.note, nullif(left(btrim(p_note), 500), ''))
   where r.shelter_id = v_shelter and r.reason = p_reason and r.resolved_at is null
   returning r.id into v_id;
  if v_id is null then
    insert into public.reports (shelter_id, reason, note) values (v_shelter, p_reason, nullif(left(btrim(p_note), 500), ''));
  end if;
  return 'ok';
end $$;
drop function public.search_shelters(double precision, double precision, text, boolean, boolean, boolean, boolean, boolean, boolean, int, boolean);
create function public.search_shelters(
  p_lat double precision, p_lng double precision, p_group text,
  p_open_now boolean default false, p_no_id boolean default false, p_pets boolean default false,
  p_wheelchair boolean default false, p_youth boolean default false, p_veterans boolean default false,
  p_limit int default 20, p_demo boolean default false)
returns table (
  id uuid, name text, org_name text, address text, city text, phone text, landmark text, bus_stop text,
  bus_route text, directions text, lat double precision, lng double precision, distance_mi double precision,
  free_count int, capacity int, unit text, updated_at timestamptz, status text, closed_reason text,
  has_hours boolean, open_now boolean, closing_soon boolean, today_start time, today_end time,
  id_policy text, accepts_pets boolean, wheelchair boolean, is_demo boolean, timezone text, slug text)
language sql stable security definer set search_path = '' as $$
  select s.id, s.name, o.legal_name, s.address, s.city, s.phone, s.landmark, s.bus_stop, s.bus_route, s.directions,
    s.lat, s.lng,
    3958.8 * 2 * asin(sqrt(power(sin(radians(s.lat - p_lat) / 2), 2)
      + cos(radians(p_lat)) * cos(radians(s.lat)) * power(sin(radians(s.lng - p_lng) / 2), 2))),
    a.free_count, a.capacity, a.unit, a.updated_at, coalesce(st.status, 'open'), st.reason,
    i.has_hours, i.open_now, i.closing_soon, i.today_start, i.today_end,
    s.id_policy, s.accepts_pets, s.wheelchair, (s.is_demo or o.is_demo), s.timezone, s.slug
  from public.shelters s
  join public.organizations o on o.id = s.org_id and o.status = 'approved'
  left join public.availability a on a.shelter_id = s.id and a.grp = p_group
  left join public.shelter_status st on st.shelter_id = s.id
  cross join lateral private.intake(s.id, s.timezone) i
  where s.approval = 'approved' and (s.is_demo or o.is_demo) = coalesce(p_demo, false)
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

revoke execute on function public.shelter_public(text), public.shelter_point(text), public.submit_report(text, text, text), public.search_shelters(double precision, double precision, text, boolean, boolean, boolean, boolean, boolean, boolean, int, boolean) from public;
grant execute on function public.shelter_public(text), public.shelter_point(text), public.submit_report(text, text, text), public.search_shelters(double precision, double precision, text, boolean, boolean, boolean, boolean, boolean, boolean, int, boolean) to anon, authenticated;
