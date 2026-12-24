-- Who is applying
-- The email that applies becomes the organization's admin sign-in, so the reviewer must see it before approving.
-- Developers only: everyone else gets no rows.
create function public.dev_applicants()
returns table (org_id uuid, email text, confirmed boolean)
language sql stable security definer set search_path = '' as $$
  select o.id, u.email::text, coalesce(u."emailVerified", false)
  from public.organizations o join auth."user" u on u.id = o.created_by
  where private.is_developer()
$$;
revoke execute on function public.dev_applicants() from public;
grant execute on function public.dev_applicants() to authenticated;
