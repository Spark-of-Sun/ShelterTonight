-- Activity: every account can see what it has done; an organization admin can see what everyone in the organization did.
create index audit_log_actor_idx on public.audit_log (actor, at desc);
create index availability_log_actor_idx on public.availability_log (actor, at desc);

-- Handling a report and making or revoking an API key are now recorded too. Notes and keys are never copied into the log.
create function private.audit_report(p_report bigint, p_action text, p_result text) returns void
language sql volatile security definer set search_path = '' as $$
  select private.audit(s.org_id, p_action, 'shelter', s.id::text, jsonb_strip_nulls(jsonb_build_object('reason', r.reason, 'result', p_result)))
    from public.reports r join public.shelters s on s.id = r.shelter_id where r.id = p_report
$$;
revoke execute on function private.audit_report(bigint, text, text) from public;

create or replace function public.ask_manager(p_report bigint) returns jsonb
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
  perform private.audit_report(p_report, 'report.asked', null);
  return jsonb_build_object('result', 'ok');
end $$;

create or replace function public.answer_report(p_report bigint, p_answer text, p_note text default null) returns jsonb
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
  perform private.audit_report(p_report, 'report.answered', p_answer);
  return jsonb_build_object('result', 'ok');
end $$;

create or replace function public.close_report(p_report bigint, p_outcome text, p_note text default null) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
begin
  if not private.can_handle_report(p_report) then return jsonb_build_object('result', 'denied'); end if;
  if p_outcome is null or p_outcome not in ('fixed', 'correct', 'unclear') then return jsonb_build_object('result', 'invalid'); end if;
  update public.reports set outcome = p_outcome, resolved_at = now(), resolved_by = private.actor_name(),
         resolution = nullif(left(btrim(p_note), 300), '')
   where id = p_report and resolved_at is null;
  if not found then return jsonb_build_object('result', 'closed'); end if;
  perform private.audit_report(p_report, 'report.closed', p_outcome);
  return jsonb_build_object('result', 'ok');
end $$;

create or replace function public.reopen_report(p_report bigint) returns jsonb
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
  perform private.audit_report(p_report, 'report.reopened', null);
  return jsonb_build_object('result', 'ok');
end $$;

create or replace function public.create_api_key(p_name text, p_hash text, p_prefix text) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
begin
  if not public.is_api_account() then return jsonb_build_object('result', 'denied'); end if;
  if (select count(*) from public.api_keys k where k.user_id = (select auth.uid()) and k.revoked_at is null) >= 5 then
    return jsonb_build_object('result', 'too_many');
  end if;
  insert into public.api_keys (user_id, name, prefix, key_hash)
  values ((select auth.uid()), left(btrim(coalesce(nullif(p_name, ''), 'My app')), 80), left(p_prefix, 20), lower(p_hash));
  perform private.audit(null, 'key.created', 'api_key', left(p_prefix, 20), jsonb_build_object('name', left(btrim(coalesce(nullif(p_name, ''), 'My app')), 80)));
  return jsonb_build_object('result', 'ok');
end $$;

create or replace function public.revoke_api_key(p_id bigint) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare k public.api_keys;
begin
  update public.api_keys set revoked_at = now()
   where id = p_id and user_id = (select auth.uid()) and revoked_at is null returning * into k;
  if k.id is null then return jsonb_build_object('result', 'denied'); end if;
  perform private.audit(null, 'key.revoked', 'api_key', k.prefix, jsonb_build_object('name', k.name));
  return jsonb_build_object('result', 'ok');
end $$;

-- Newest first. Without p_org: the caller's own actions. With p_org: everything in that organization, for its admin only.
create function public.activity(p_org uuid default null, p_actor text default null, p_skip int default 0, p_limit int default 51)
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
         -- People outside the organization are shown as ShelterSafe, without a name.
         case when e.actor = v_me then 'You'
              when m.id is not null then coalesce(nullif(m.display_name, ''), m.invite_email)
              else 'ShelterSafe' end,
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
revoke execute on function public.activity(uuid, text, int, int) from public, anon;
grant execute on function public.activity(uuid, text, int, int) to authenticated;
