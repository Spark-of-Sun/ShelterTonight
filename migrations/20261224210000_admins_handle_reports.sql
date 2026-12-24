-- Organization admins handle wrong-information reports
-- The admin decides and closes. If only the front desk can know, the admin asks the shelter's manager, who answers.
-- Managers see and answer reports about their own shelter but cannot close them.
alter table public.reports
  add column outcome     text check (outcome in ('fixed', 'correct', 'unclear')),
  add column asked_at    timestamptz,
  add column asked_by    text,
  add column answer      text check (answer in ('fixed', 'correct')),
  add column answer_note text check (length(answer_note) <= 300),
  add column answered_at timestamptz,
  add column answered_by text;

create function private.can_handle_report(p_report bigint) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.reports r join public.shelters s on s.id = r.shelter_id
                  where r.id = p_report and private.is_org_admin(s.org_id))
$$;
revoke execute on function private.can_handle_report(bigint) from public;

create function public.ask_manager(p_report bigint) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
begin
  if not private.can_handle_report(p_report) then return jsonb_build_object('result', 'denied'); end if;
  if not exists (select 1 from public.reports r join public.assignments a on a.shelter_id = r.shelter_id
                   join public.memberships m on m.id = a.membership_id
                  where r.id = p_report and m.active and m.role = 'manager') then
    return jsonb_build_object('result', 'no_manager');
  end if;
  update public.reports set asked_at = now(), asked_by = private.actor_name(),
         answer = null, answer_note = null, answered_at = null, answered_by = null
   where id = p_report and resolved_at is null;
  if not found then return jsonb_build_object('result', 'closed'); end if;
  return jsonb_build_object('result', 'ok');
end $$;

create function public.answer_report(p_report bigint, p_answer text, p_note text default null) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare v_shelter uuid;
begin
  select r.shelter_id into v_shelter from public.reports r where r.id = p_report;
  if v_shelter is null or not private.is_assigned(v_shelter) then return jsonb_build_object('result', 'denied'); end if;
  if p_answer is null or p_answer not in ('fixed', 'correct') then return jsonb_build_object('result', 'invalid'); end if;
  update public.reports set answer = p_answer, answer_note = nullif(left(btrim(p_note), 300), ''),
         answered_at = now(), answered_by = private.actor_name()
   where id = p_report and resolved_at is null;
  if not found then return jsonb_build_object('result', 'closed'); end if;
  return jsonb_build_object('result', 'ok');
end $$;

create function public.close_report(p_report bigint, p_outcome text, p_note text default null) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
begin
  if not private.can_handle_report(p_report) then return jsonb_build_object('result', 'denied'); end if;
  if p_outcome is null or p_outcome not in ('fixed', 'correct', 'unclear') then return jsonb_build_object('result', 'invalid'); end if;
  update public.reports set outcome = p_outcome, resolved_at = now(), resolved_by = private.actor_name(),
         resolution = nullif(left(btrim(p_note), 300), '')
   where id = p_report and resolved_at is null;
  if not found then return jsonb_build_object('result', 'closed'); end if;
  return jsonb_build_object('result', 'ok');
end $$;

-- Undo a close. Refused when visitors have already opened a newer report about the same thing.
create function public.reopen_report(p_report bigint) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
begin
  if not private.can_handle_report(p_report) then return jsonb_build_object('result', 'denied'); end if;
  if exists (select 1 from public.reports r join public.reports o on o.shelter_id = r.shelter_id and o.reason = r.reason
              where r.id = p_report and o.id <> r.id and o.resolved_at is null) then
    return jsonb_build_object('result', 'newer');
  end if;
  update public.reports set outcome = null, resolved_at = null, resolved_by = null, resolution = null,
         asked_at = null, asked_by = null, answer = null, answer_note = null, answered_at = null, answered_by = null
   where id = p_report;
  return jsonb_build_object('result', 'ok');
end $$;

revoke execute on function public.ask_manager(bigint), public.answer_report(bigint, text, text),
  public.close_report(bigint, text, text), public.reopen_report(bigint) from public, anon;
grant execute on function public.ask_manager(bigint), public.answer_report(bigint, text, text),
  public.close_report(bigint, text, text), public.reopen_report(bigint) to authenticated;

-- Replaced by the functions above.
drop function public.resolve_report(bigint, text);
drop function public.set_report_seen(bigint, boolean);

-- Sample reports, for the sample organizations only.
insert into public.reports (shelter_id, reason, note, times, first_at, last_at, asked_at, asked_by, answer, answer_note, answered_at, answered_by, outcome, resolved_at, resolved_by, resolution)
select s.id, v.reason, v.note, v.times, now() - v.first_ago, now() - v.last_ago,
       now() - v.asked_ago, case when v.asked_ago is not null then 'Dana Whitfield' end,
       v.answer, v.answer_note, now() - v.answered_ago, v.answered_by,
       v.outcome, now() - v.closed_ago, case when v.closed_ago is not null then 'Dana Whitfield' end, v.resolution
from (values
  ('Capitol Hill Family Rooms', 'wrong_address', 'The door is on Belmont Ave, not on Olive Way.', 3, interval '20 hours', interval '3 hours', null::interval, null, null, null::interval, null, null, null::interval, null),
  ('Pioneer Square Women''s Place', 'closed', 'Nobody answered the door at 8 PM.', 1, interval '5 hours', interval '5 hours', interval '4 hours', 'correct', 'We were open. The bell was broken and is fixed now.', interval '3 hours', 'Priya Raman', null, null, null),
  ('Belltown Overnight Mat Program', 'full', null, 2, interval '2 hours', interval '1 hour', interval '40 minutes', null, null, null, null, null, null, null),
  ('U District Youth Shelter', 'wrong_rules', 'They asked for ID.', 1, interval '3 days', interval '3 days', null, null, null, null, null, 'fixed', interval '2 days', 'ID rule updated in the listing')
) as v(shelter, reason, note, times, first_ago, last_ago, asked_ago, answer, answer_note, answered_ago, answered_by, outcome, closed_ago, resolution)
join public.shelters s on s.name = v.shelter and s.is_demo;
