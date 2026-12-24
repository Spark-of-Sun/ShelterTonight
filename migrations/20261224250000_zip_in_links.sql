-- Shelter addresses are /ZIP/name, for example /98104/pioneer-square-womens-place, so search results carry the ZIP code.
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
  id_policy text, accepts_pets boolean, wheelchair boolean, is_demo boolean, timezone text, slug text, zip text)
language sql stable security definer set search_path = '' as $$
  select s.id, s.name, o.legal_name, s.address, s.city, s.phone, s.landmark, s.bus_stop, s.bus_route, s.directions,
    s.lat, s.lng,
    3958.8 * 2 * asin(sqrt(power(sin(radians(s.lat - p_lat) / 2), 2)
      + cos(radians(p_lat)) * cos(radians(s.lat)) * power(sin(radians(s.lng - p_lng) / 2), 2))),
    a.free_count, a.capacity, a.unit, a.updated_at, coalesce(st.status, 'open'), st.reason,
    i.has_hours, i.open_now, i.closing_soon, i.today_start, i.today_end,
    s.id_policy, s.accepts_pets, s.wheelchair, (s.is_demo or o.is_demo), s.timezone, s.slug, coalesce(s.zip, lower(s.state))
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
