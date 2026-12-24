-- tonight plan: check-in windows
-- Minutes until each listed shelter's current or next check-in window opens and closes, in the shelter's own
-- time zone (so daylight saving changes and windows that cross midnight are right). Used by src/lib/plan.ts.
--   opens_in  = 0 when check-in is open now
--   closes_in = null when check-in never closes
--   for_youth / for_veterans: a plan skips these unless the visitor says they belong to that group
-- Only listed shelters are returned, like every other public function.
create function public.intake_windows(p_ids uuid[])
returns table (id uuid, opens_in int, closes_in int, opens_at timestamptz, closes_at timestamptz, for_youth boolean, for_veterans boolean)
language sql stable security definer set search_path = '' as $$
  select distinct on (s.id) s.id,
    greatest(0, ceil(extract(epoch from w.opens - now()) / 60))::int,
    case when h.intake_start = h.intake_end then null else floor(extract(epoch from w.closes - now()) / 60)::int end,
    w.opens, case when h.intake_start = h.intake_end then null else w.closes end,
    s.serves_youth, s.serves_veterans
  from public.shelters s
  join public.organizations o on o.id = s.org_id and o.status = 'approved'
  cross join lateral (select (now() at time zone s.timezone)::date as today) t
  cross join generate_series(-1, 1) as k(n)
  join public.shelter_hours h on h.shelter_id = s.id and h.day = extract(dow from t.today + k.n)::int
  cross join lateral (select
    ((t.today + k.n) + h.intake_start) at time zone s.timezone as opens,
    ((t.today + k.n + case when h.intake_end <= h.intake_start then 1 else 0 end) + h.intake_end) at time zone s.timezone as closes) w
  where s.id = any (p_ids[1:50]) and s.approval = 'approved' and w.closes > now()
  order by s.id, w.opens
$$;
revoke execute on function public.intake_windows(uuid[]) from public;
grant execute on function public.intake_windows(uuid[]) to anon, authenticated;
