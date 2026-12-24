-- Live and Demo
-- Live shows only real shelters, Demo only samples. Every public function takes p_demo and defaults to false,
-- so a caller that forgets to ask gets real shelters and never a made-up one.

-- A shelter is a sample exactly when its organization is. (Before this, a sample admin's new shelter counted as real.)
create or replace function private.shelters_guard() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then return new; end if;   -- migrations and seed data
  if tg_op = 'INSERT' then
    new.approval := 'proposed';
    new.created_by := auth.uid();
    select o.is_demo into new.is_demo from public.organizations o where o.id = new.org_id;   -- a sample organization can only add samples
    new.is_demo := coalesce(new.is_demo, false);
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
update public.shelters s set is_demo = o.is_demo from public.organizations o where o.id = s.org_id and s.is_demo <> o.is_demo;

drop function public.search_shelters(double precision, double precision, text, boolean, boolean, boolean, boolean, boolean, boolean, int);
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
revoke execute on function public.search_shelters(double precision, double precision, text, boolean, boolean, boolean, boolean, boolean, boolean, int, boolean) from public;
grant execute on function public.search_shelters(double precision, double precision, text, boolean, boolean, boolean, boolean, boolean, boolean, int, boolean) to anon, authenticated;

drop function public.shelter_point(uuid);
create function public.shelter_point(p_id uuid)
returns table (lat double precision, lng double precision, serves_men boolean, serves_women boolean,
               serves_families boolean, listed boolean, is_demo boolean)
language sql stable security definer set search_path = '' as $$
  select s.lat, s.lng, s.serves_men, s.serves_women, s.serves_families,
         (s.approval = 'approved' and o.status = 'approved'), (s.is_demo or o.is_demo)
  from public.shelters s join public.organizations o on o.id = s.org_id
  where s.id = p_id
$$;
revoke execute on function public.shelter_point(uuid) from public;
grant execute on function public.shelter_point(uuid) to anon, authenticated;

drop function public.open_shelters();
create function public.open_shelters(p_demo boolean default false) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', s.id, 'name', s.name, 'operator', o.legal_name,
    'address', s.address, 'city', s.city, 'state', s.state, 'zip', s.zip, 'lat', s.lat, 'lng', s.lng, 'timezone', s.timezone,
    'phone', coalesce(s.phone, o.public_phone), 'landmark', s.landmark, 'directions', s.directions,
    'bus_stop', s.bus_stop, 'bus_route', s.bus_route, 'free_ride', s.free_ride,
    'serves', jsonb_build_object('men', s.serves_men, 'women', s.serves_women, 'families', s.serves_families,
                                 'youth', s.serves_youth, 'veterans', s.serves_veterans),
    'rules', jsonb_build_object('gender', s.gender_policy, 'age', s.age_limits, 'children', s.children_policy, 'id', s.id_policy,
                                'checkout', s.checkout_time, 'cost', s.cost, 'max_stay', s.max_stay, 'curfew', s.curfew,
                                'bags', s.bag_limits, 'main', s.main_rules, 'pets', s.accepts_pets, 'pet_policy', s.pet_policy),
    'services', jsonb_build_object('meals', s.meals, 'showers', s.showers, 'wheelchair', s.wheelchair,
                                   'languages', s.languages, 'what_to_bring', s.what_to_bring),
    'status', jsonb_build_object('open', coalesce(st.status, 'open') = 'open', 'closed_reason', st.reason, 'updated_at', st.updated_at),
    'intake', jsonb_build_object('open_now', i.open_now, 'closing_soon', i.closing_soon, 'today_start', i.today_start,
                                 'today_end', i.today_end, 'note', s.hours_note,
                                 'week', coalesce((select jsonb_agg(jsonb_build_object('day', h.day, 'start', h.intake_start, 'end', h.intake_end) order by h.day)
                                                   from public.shelter_hours h where h.shelter_id = s.id), '[]'::jsonb)),
    'beds', coalesce((select jsonb_agg(jsonb_build_object('group', a.grp, 'free', a.free_count, 'total', a.capacity,
                                                          'unit', a.unit, 'updated_at', a.updated_at) order by a.grp)
                      from public.availability a where a.shelter_id = s.id), '[]'::jsonb)
  ) order by s.name), '[]'::jsonb)
  from public.shelters s
  join public.organizations o on o.id = s.org_id and o.status = 'approved'
  left join public.shelter_status st on st.shelter_id = s.id
  cross join lateral private.intake(s.id, s.timezone) i
  where s.approval = 'approved' and (s.is_demo or o.is_demo) = coalesce(p_demo, false)
$$;
revoke execute on function public.open_shelters(boolean) from public;
grant execute on function public.open_shelters(boolean) to anon, authenticated;

-- The numbers on the front page. Free places count only while visitors may see them: confirmed in the last
-- 12 hours, at a shelter that has not closed check-in.
create function public.shelter_totals(p_demo boolean default false) returns jsonb
language sql stable security definer set search_path = '' as $$
  with listed as (
    select s.id, coalesce(st.status, 'open') = 'open' as open
    from public.shelters s
    join public.organizations o on o.id = s.org_id and o.status = 'approved'
    left join public.shelter_status st on st.shelter_id = s.id
    where s.approval = 'approved' and (s.is_demo or o.is_demo) = coalesce(p_demo, false)
  ), places as (
    select a.unit, a.capacity, case when l.open and a.updated_at > now() - interval '12 hours' then a.free_count else 0 end as free
    from public.availability a join listed l on l.id = a.shelter_id
  )
  select jsonb_build_object(
    'shelters', (select count(*) from listed),
    'beds', (select coalesce(sum(capacity), 0) from places where unit = 'beds'),
    'beds_free', (select coalesce(sum(free), 0) from places where unit = 'beds'),
    'rooms', (select coalesce(sum(capacity), 0) from places where unit = 'rooms'),
    'rooms_free', (select coalesce(sum(free), 0) from places where unit = 'rooms'))
$$;
revoke execute on function public.shelter_totals(boolean) from public;
grant execute on function public.shelter_totals(boolean) to anon, authenticated;
