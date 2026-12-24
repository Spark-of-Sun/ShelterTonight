-- demo keeps itself fresh
-- The sample listings have no staff, so within hours every count would pass the 12-hour limit and be hidden.
-- This remembers how each SAMPLE row should look and puts it back once it has drifted 90 minutes past that.
-- Real organizations (is_demo = false) are never touched, and some samples stay deliberately old, to show
-- how the site treats a count nobody has confirmed.
create table public.demo_baseline (
  shelter_id  uuid not null references public.shelters(id) on delete cascade,
  grp         text not null,
  free_count  int not null,
  age_minutes int not null,
  primary key (shelter_id, grp)
);
alter table public.demo_baseline enable row level security;
-- No grants and no policies: only the functions below read it.

insert into public.demo_baseline (shelter_id, grp, free_count, age_minutes)
select v.id::uuid, v.grp, v.free, v.age from (values
  ('00000000-0000-4000-8000-000000000001', 'men', 7, 20), ('00000000-0000-4000-8000-000000000001', 'women', 2, 25),
  ('00000000-0000-4000-8000-000000000002', 'women', 3, 15),
  ('00000000-0000-4000-8000-000000000003', 'families', 0, 25),
  ('00000000-0000-4000-8000-000000000004', 'men', 12, 20),
  ('00000000-0000-4000-8000-000000000005', 'men', 2, 300), ('00000000-0000-4000-8000-000000000005', 'women', 4, 300),
  ('00000000-0000-4000-8000-000000000006', 'men', 1, 900), ('00000000-0000-4000-8000-000000000006', 'women', 2, 900),
  ('00000000-0000-4000-8000-000000000007', 'men', 0, 15), ('00000000-0000-4000-8000-000000000007', 'women', 0, 15),
  ('00000000-0000-4000-8000-000000000008', 'families', 2, 25), ('00000000-0000-4000-8000-000000000008', 'women', 3, 25),
  ('00000000-0000-4000-8000-000000000010', 'men', 18, 25),
  ('00000000-0000-4000-8000-000000000011', 'families', 1, 25),
  ('00000000-0000-4000-8000-000000000012', 'women', 6, 800)
) as v(id, grp, free, age)
join public.shelters s on s.id = v.id::uuid and s.is_demo;

create function public.demo_keep_fresh() returns int
language plpgsql volatile security definer set search_path = '' as $$
declare n int;
begin
  update public.availability a
     set free_count = least(b.free_count, a.capacity), updated_at = now() - make_interval(mins => b.age_minutes),
         updated_by = null, updated_by_name = 'Sample data', version = a.version + 1
    from public.demo_baseline b join public.shelters s on s.id = b.shelter_id and s.is_demo
   where a.shelter_id = b.shelter_id and a.grp = b.grp
     and (a.updated_at is null or a.updated_at < now() - make_interval(mins => b.age_minutes + 90));
  get diagnostics n = row_count;
  -- A sample shelter that a tester closed opens again after 90 minutes.
  update public.shelter_status st set status = 'open', reason = null, updated_at = now(), updated_by = null, updated_by_name = 'Sample data'
    from public.shelters s
   where s.id = st.shelter_id and s.is_demo and st.status = 'closed' and st.updated_at < now() - interval '90 minutes'
     and exists (select 1 from public.demo_baseline b where b.shelter_id = st.shelter_id);
  return n;
end $$;
revoke execute on function public.demo_keep_fresh() from public;
grant execute on function public.demo_keep_fresh() to anon, authenticated;

-- The public "Try both sides" page (/demo) lets anyone play the front desk of a SAMPLE shelter.
-- It can set a sample count between 0 and capacity, and nothing else. demo_keep_fresh() puts it back later.
create function public.demo_set_beds(p_shelter uuid, p_grp text, p_new int) returns text
language plpgsql volatile security definer set search_path = '' as $$
declare v_old int; v_cap int;
begin
  select a.free_count, a.capacity into v_old, v_cap
    from public.availability a
    join public.demo_baseline b on b.shelter_id = a.shelter_id and b.grp = a.grp
    join public.shelters s on s.id = a.shelter_id and s.is_demo and s.approval = 'approved'
    join public.organizations o on o.id = s.org_id and o.is_demo and o.status = 'approved'
   where a.shelter_id = p_shelter and a.grp = p_grp for update of a;
  if not found then return 'denied'; end if;
  if p_new is null or p_new < 0 or p_new > v_cap then return 'invalid'; end if;
  if (select count(*) from public.availability_log l where l.shelter_id = p_shelter and l.actor_name = 'Demo visitor'
        and l.at > now() - interval '1 hour') >= 300 then return 'limited'; end if;
  update public.availability a set free_count = p_new, updated_at = now(), updated_by = null,
         updated_by_name = 'Demo visitor', version = a.version + 1
   where a.shelter_id = p_shelter and a.grp = p_grp;
  insert into public.availability_log (shelter_id, grp, kind, old_value, new_value, actor, actor_name)
  values (p_shelter, p_grp, 'count', v_old::text, p_new::text, null, 'Demo visitor');
  return 'ok';
end $$;
revoke execute on function public.demo_set_beds(uuid, text, int) from public;
grant execute on function public.demo_set_beds(uuid, text, int) to anon, authenticated;
