-- The project is now called ShelterTonight.
create or replace function public.activity(p_org uuid default null, p_actor text default null, p_skip int default 0, p_limit int default 51)
returns table (at timestamptz, action text, details jsonb, shelter text, org text, who text, mine boolean)
language plpgsql stable security definer set search_path = '' as $$
declare v_me text := (select auth.uid());
begin
  if v_me is null or (p_org is not null and not private.is_org_admin(p_org)) then return; end if;
  return query
  with e as (
    select l.at, l.id, l.actor, l.action, l.details, l.org_id,
           case when l.record_type = 'shelter' then l.record_id end as shelter_id
      from public.audit_log l
     where (p_org is null and l.actor = v_me) or l.org_id = p_org
    union all
    select b.at, b.id, b.actor, 'beds.' || b.kind,
           jsonb_strip_nulls(jsonb_build_object('grp', b.grp, 'old', b.old_value, 'new', b.new_value)), s.org_id, s.id::text
      from public.availability_log b join public.shelters s on s.id = b.shelter_id
     where b.kind <> 'capacity' and ((p_org is null and b.actor = v_me) or s.org_id = p_org))
  select e.at, e.action, e.details, s.name, o.legal_name,
         -- People outside the organization are shown as ShelterTonight, without a name.
         case when e.actor = v_me then 'You'
              when m.id is not null then coalesce(nullif(m.display_name, ''), m.invite_email)
              else 'ShelterTonight' end,
         coalesce(e.actor = v_me, false)
    from e
    left join public.shelters s on s.id::text = e.shelter_id
    left join public.organizations o on o.id = e.org_id
    left join lateral (select x.id, x.display_name, x.invite_email from public.memberships x
                        where x.org_id = e.org_id and x.user_id = e.actor limit 1) m on true
   where p_actor is null or e.actor = p_actor
   order by e.at desc, e.id desc
   offset greatest(coalesce(p_skip, 0), 0) limit least(greatest(coalesce(p_limit, 51), 1), 101);
end $$;

update public.organizations set proof = replace(proof, 'BedTonight', 'ShelterTonight') where is_demo and proof like '%BedTonight%';
