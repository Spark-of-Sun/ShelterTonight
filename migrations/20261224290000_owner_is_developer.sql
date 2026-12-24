-- The owner of this site becomes a developer at their next sign-in, so nobody has to run SQL after a deploy.
-- Only a SHA-256 of the owner's email address is kept here, because this repository is public.
-- To change the owner, add a new migration that replaces the value:
--   printf %s 'you@example.com' | sha256sum      (lower case, no spaces)
create table private.owner_emails (email_sha256 text primary key check (email_sha256 ~ '^[0-9a-f]{64}$'));
insert into private.owner_emails values ('1ed54fb46444bdab14a4bf1b24b9bebddae57340a2bc3c4bad8b42d6b8b31021');

-- Same as before, plus the owner check. It needs a confirmed email, so typing the address at sign-up is not enough.
create or replace function public.claim_invites() returns int
language plpgsql volatile security definer set search_path = '' as $$
declare n int; k int := 0;
begin
  if auth.uid() is null or not coalesce((auth.jwt() ->> 'email_verified')::boolean, false) then return 0; end if;
  insert into public.developers (user_id)
    select auth.uid() from private.owner_emails o where o.email_sha256 = encode(sha256(convert_to(lower(auth.email()), 'UTF8')), 'hex')
    on conflict do nothing;
  update public.memberships m set user_id = auth.uid()
   where m.user_id is null and m.role = 'admin' and lower(m.invite_email) = lower(auth.email());
  get diagnostics n = row_count;
  if not exists (select 1 from public.memberships m where m.user_id = auth.uid() and m.role = 'manager' and m.active) then
    update public.memberships m set user_id = auth.uid()
     where m.id = (select min(x.id) from public.memberships x
                    where x.user_id is null and x.role = 'manager' and x.active and lower(x.invite_email) = lower(auth.email()));
    get diagnostics k = row_count;
  end if;
  return n + k;
end $$;
