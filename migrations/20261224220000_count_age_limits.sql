-- Counts are confirmed for 4 hours and hidden after 24 (was 2 and 12). The same limits are in src/lib/util.ts.
create or replace function public.shelter_totals(p_demo boolean default false) returns jsonb
language sql stable security definer set search_path = '' as $$
  with listed as (
    select s.id, coalesce(st.status, 'open') = 'open' as open
    from public.shelters s
    join public.organizations o on o.id = s.org_id and o.status = 'approved'
    left join public.shelter_status st on st.shelter_id = s.id
    where s.approval = 'approved' and (s.is_demo or o.is_demo) = coalesce(p_demo, false)
  ), places as (
    select a.unit, a.capacity, case when l.open and a.updated_at > now() - interval '24 hours' then a.free_count else 0 end as free
    from public.availability a join listed l on l.id = a.shelter_id
  )
  select jsonb_build_object(
    'shelters', (select count(*) from listed),
    'beds', (select coalesce(sum(capacity), 0) from places where unit = 'beds'),
    'beds_free', (select coalesce(sum(free), 0) from places where unit = 'beds'),
    'rooms', (select coalesce(sum(capacity), 0) from places where unit = 'rooms'),
    'rooms_free', (select coalesce(sum(free), 0) from places where unit = 'rooms'))
$$;

-- Sample ages that show all three labels under the new limits.
create or replace function public.dev_refresh_demo() returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare n int;
begin
  if not private.is_developer() then return jsonb_build_object('result', 'denied'); end if;
  with d as (
    select a.shelter_id, a.grp, row_number() over (order by a.shelter_id, a.grp) as rn
    from public.availability a join public.shelters s on s.id = a.shelter_id where s.is_demo)
  update public.availability a
     set updated_at = now() - case (d.rn % 5) when 0 then interval '20 minutes' when 1 then interval '55 minutes'
                                              when 2 then interval '8 hours' when 3 then interval '90 minutes'
                                              else interval '30 hours' end,
         updated_by_name = 'Shelter staff', version = a.version + 1
    from d where a.shelter_id = d.shelter_id and a.grp = d.grp;
  get diagnostics n = row_count;
  perform private.audit(null, 'demo.refreshed', 'availability', null, jsonb_build_object('rows', n));
  return jsonb_build_object('result', 'ok', 'rows', n);
end $$;

update public.availability a set updated_at = a.updated_at - interval '15 hours'
  from public.shelters s
 where s.id = a.shelter_id and s.is_demo and a.updated_at between now() - interval '24 hours' and now() - interval '12 hours';
