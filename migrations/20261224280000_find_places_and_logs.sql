-- 1) Places are found however people spell them: St Louis / Saint Louis, Canon City / Cañon City, Winston Salem.
--    src/lib/places.ts makes the same key from the typed text.
create function private.place_key(p_name text) returns text
language sql immutable parallel safe set search_path = '' as $$
  select regexp_replace(regexp_replace(regexp_replace(
    btrim(regexp_replace(regexp_replace(regexp_replace(normalize(lower(p_name), NFD), '[\u0300-\u036f]', '', 'g'), '[''’`.]', '', 'g'), '[^a-z0-9]+', ' ', 'g')),
    '\ysaint\y', 'st', 'g'), '\yfort\y', 'ft', 'g'), '\ymount\y', 'mt', 'g')
$$;
revoke execute on function private.place_key(text) from public;
alter table public.places add column search_key text generated always as (private.place_key(name)) stored;
create index places_search_key_idx on public.places (search_key);

-- The Census lists some cities only under an official name that nobody types.
insert into public.places (name, state, lat, lng, land_area)
select v.name, p.state, p.lat, p.lng, p.land_area
from (values
  ('Honolulu', 'Urban Honolulu', 'HI'), ('Boise', 'Boise City', 'ID'), ('Indianapolis', 'Indianapolis city', 'IN'), ('Nashville', 'Nashville-Davidson', 'TN'),
  ('Lexington', 'Lexington-Fayette', 'KY'), ('Louisville', 'Louisville/Jefferson County metro government', 'KY'), ('Augusta', 'Augusta-Richmond County', 'GA'),
  ('Macon', 'Macon-Bibb County', 'GA'), ('Athens', 'Athens-Clarke County', 'GA'), ('Cusseta', 'Cusseta-Chattahoochee County', 'GA'), ('Georgetown', 'Georgetown-Quitman County', 'GA'),
  ('Butte', 'Butte-Silver Bow', 'MT'), ('Anaconda', 'Anaconda-Deer Lodge County', 'MT'), ('Hartsville', 'Hartsville/Trousdale County', 'TN'), ('Lynchburg', 'Lynchburg, Moore County', 'TN'),
  ('Ventura', 'San Buenaventura (Ventura)', 'CA'), ('Paso Robles', 'El Paso de Robles (Paso Robles)', 'CA'), ('Milford', 'Milford city', 'CT'),
  ('New York City', 'New York', 'NY'), ('NYC', 'New York', 'NY')
) as v(name, official, state)
join public.places p on p.name = v.official and p.state = v.state;
-- The five boroughs, from the ZIP codes in their centers.
insert into public.places (name, state, lat, lng, land_area)
select v.name, 'NY', z.lat, z.lng, v.area
from (values ('Manhattan', '10001', 58690000), ('Brooklyn', '11201', 179700000), ('Queens', '11101', 281500000), ('Bronx', '10451', 109200000), ('The Bronx', '10451', 109200000), ('Staten Island', '10301', 149000000)) as v(name, zip, area)
join public.zip_codes z on z.zip = v.zip;

-- 2) A second visitor's note about the same problem was thrown away. Keep both.
create or replace function public.submit_report(p_shelter text, p_reason text, p_note text default null) returns text
language plpgsql volatile security definer set search_path = '' as $$
declare v_shelter uuid := private.shelter_ref(p_shelter); v_recent int; v_id bigint; v_note text := nullif(left(btrim(p_note), 500), '');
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
         note = case when v_note is null or position(v_note in coalesce(r.note, '')) > 0 then r.note
                     else left(concat_ws(' / ', r.note, v_note), 500) end
   where r.shelter_id = v_shelter and r.reason = p_reason and r.resolved_at is null
   returning r.id into v_id;
  if v_id is null then
    insert into public.reports (shelter_id, reason, note) values (v_shelter, p_reason, v_note);
  end if;
  return 'ok';
end $$;

-- 3) A review was written to the activity log twice: once as the decision and once as "edited".
create or replace function private.organizations_after() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is not null and (tg_op = 'INSERT' or new.reviewed_at is not distinct from old.reviewed_at) then
    perform private.audit(new.id, case when tg_op = 'INSERT' then 'org.applied' else 'org.edited' end,
      'organization', new.id::text, jsonb_build_object('legal_name', new.legal_name, 'status', new.status));
  end if;
  return null;
end $$;
