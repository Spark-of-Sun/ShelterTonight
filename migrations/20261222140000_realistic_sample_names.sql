-- realistic sample names
-- Replaces "Demo:" labels in the sample data with realistic (still fictional) names.
-- Rows stay flagged is_demo internally, and phone numbers stay in the fictional 555-01xx range.
-- Every statement is safe to run twice.
update public.organizations set legal_name = 'Emerald City Shelter Alliance' where legal_name = 'Demo: Emerald Shelter Alliance';
update public.organizations set legal_name = 'Eastside & South County Housing Services' where legal_name = 'Demo: Eastside & South County Shelter Services';
update public.organizations set legal_name = 'Harbor Light Faith Network' where legal_name = 'Demo: Harbor Faith Network';
update public.organizations set legal_name = 'Lake City Community Kitchen' where legal_name = 'Demo: Lake City Community Kitchen (application)';
update public.organizations set legal_name = 'Northgate Outreach Collective' where legal_name = 'Demo: Suspended Example Org';
update public.organizations set proof = 'Sample organization for the ShelterSafe pilot.' where is_demo and proof like 'Demo organization%';

update public.shelters set name = 'Jackson Street Overflow Shelter' where id = '00000000-0000-4000-8000-000000000009';
update public.shelters set name = 'Northgate Night Shelter', address = '10520 5th Ave NE', zip = '98125', lat = 47.7040, lng = -122.3230
  where id = '00000000-0000-4000-8000-000000000013';

update public.memberships set display_name = v.n from (values
  ('demo.admin@example.org', 'Dana Whitfield'), ('demo.manager1@example.org', 'Marco Alvarez'),
  ('demo.manager2@example.org', 'Priya Raman'), ('demo.harbor.admin@example.org', 'Grace Okafor'),
  ('demo.harbor.manager@example.org', 'Luis Romero'), ('demo.eastside.admin@example.org', 'Sam Lindqvist'),
  ('demo.eastside.manager@example.org', 'Ana Kowalczyk')) as v(e, n)
where lower(invite_email) = v.e;

update public.availability set updated_by_name = 'Shelter staff' where updated_by_name = 'Demo manager';
update public.reports set note = 'They said they were full at 9 PM.' where note = 'Demo report: they said they were full at 9 PM.';

-- dev_refresh_demo labels restaged rows; give it the same neutral name.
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
                                              when 2 then interval '4 hours' when 3 then interval '90 minutes'
                                              else interval '15 hours' end,
         updated_by_name = 'Shelter staff', version = a.version + 1
    from d where a.shelter_id = d.shelter_id and a.grp = d.grp;
  get diagnostics n = row_count;
  perform private.audit(null, 'demo.refreshed', 'availability', null, jsonb_build_object('rows', n));
  return jsonb_build_object('result', 'ok', 'rows', n);
end $$;
revoke execute on function public.dev_refresh_demo() from public, anon;
grant execute on function public.dev_refresh_demo() to authenticated;
