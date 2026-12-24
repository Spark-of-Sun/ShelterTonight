-- open data
-- Every listed shelter with only what a person looking for a bed needs. Served by the public /open/v1 URLs.
-- No staff, organization internals, reports or search data.
create or replace function public.open_shelters() returns jsonb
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
  where s.approval = 'approved'
$$;
revoke execute on function public.open_shelters() from public;
grant execute on function public.open_shelters() to anon, authenticated;
