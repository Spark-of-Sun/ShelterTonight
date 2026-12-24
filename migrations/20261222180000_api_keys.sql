-- api keys
-- Anyone with a ShelterSafe account can create API keys for the read-only shelter API (/api/v1).
-- Only a SHA-256 hash of each key is stored; the key itself is shown once when created.
create table public.api_keys (
  id          bigint generated always as identity primary key,
  user_id     text not null references auth."user"(id) on delete cascade,
  name        text not null check (length(name) between 1 and 80),
  prefix      text not null check (length(prefix) <= 20),
  key_hash    text not null unique check (key_hash ~ '^[0-9a-f]{64}$'),
  created_at  timestamptz not null default now(),
  revoked_at  timestamptz
);
create index api_keys_user_idx on public.api_keys (user_id);
alter table public.api_keys enable row level security;
create policy "api_keys_select_own" on public.api_keys for select to authenticated using (user_id = (select auth.uid()));
grant select (id, name, prefix, created_at, revoked_at) on public.api_keys to authenticated;

create or replace function public.create_api_key(p_name text, p_hash text, p_prefix text) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
begin
  if (select auth.uid()) is null then return jsonb_build_object('result', 'denied'); end if;
  if (select count(*) from public.api_keys k where k.user_id = (select auth.uid()) and k.revoked_at is null) >= 5 then
    return jsonb_build_object('result', 'too_many');
  end if;
  insert into public.api_keys (user_id, name, prefix, key_hash)
  values ((select auth.uid()), left(btrim(coalesce(nullif(p_name, ''), 'My app')), 80), left(p_prefix, 20), lower(p_hash));
  return jsonb_build_object('result', 'ok');
end $$;
revoke execute on function public.create_api_key(text, text, text) from public, anon;
grant execute on function public.create_api_key(text, text, text) to authenticated;

create or replace function public.revoke_api_key(p_id bigint) returns jsonb
language sql volatile security definer set search_path = '' as $$
  with u as (update public.api_keys set revoked_at = now()
             where id = p_id and user_id = (select auth.uid()) and revoked_at is null returning id)
  select jsonb_build_object('result', case when exists (select 1 from u) then 'ok' else 'denied' end)
$$;
revoke execute on function public.revoke_api_key(bigint) from public, anon;
grant execute on function public.revoke_api_key(bigint) to authenticated;

-- Used by the API server to check a key. Returns the key id, or null for unknown or revoked keys.
create or replace function public.api_key_check(p_hash text) returns bigint
language sql stable security definer set search_path = '' as $$
  select k.id from public.api_keys k where k.key_hash = lower(p_hash) and k.revoked_at is null
$$;
revoke execute on function public.api_key_check(text) from public;
grant execute on function public.api_key_check(text) to anon, authenticated;
