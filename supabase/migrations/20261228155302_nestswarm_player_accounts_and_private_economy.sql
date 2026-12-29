-- NestSwarm-only schema. Apply via tracked migration to the isolated project.
-- No client balance write path, no match settlement RPC, no payment integration.
create schema if not exists nest_private;
revoke all on schema nest_private from public, anon, authenticated;
grant usage on schema nest_private to authenticated, service_role;

create table public.player_profiles (
    id uuid primary key references auth.users(id) on delete cascade,
    display_name text not null check (display_name ~ '^[A-Za-z0-9_]{3,24}$'),
    online_xp bigint not null default 0 check (online_xp >= 0 and online_xp <= 9007199254740991),
    online_nectar bigint not null default 0 check (online_nectar >= 0 and online_nectar <= 9007199254740991),
    created_at timestamptz not null default now()
);
alter table public.player_profiles enable row level security;
revoke all on public.player_profiles from public, anon, authenticated, service_role;
grant select on public.player_profiles to authenticated, service_role;
-- The future trusted game service owns online balances. Restrict mutable fields.
grant update (online_xp, online_nectar) on public.player_profiles to service_role;

-- Only the Auth database may create a player row. Display name is decorative,
-- deliberately non-unique; UUID is identity. Untrusted metadata is validated
-- and never used for authorization or any balance field.
create function nest_private.create_player_profile()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
declare
    candidate text := new.raw_user_meta_data ->> 'display_name';
begin
    if candidate is null or candidate !~ '^[A-Za-z0-9_]{3,24}$' then
        candidate := 'Player_' || substr(replace(new.id::text, '-', ''), 1, 8);
    end if;
    insert into public.player_profiles(id, display_name) values (new.id, candidate)
    on conflict (id) do nothing;
    return new;
end;
$$;
revoke all on function nest_private.create_player_profile() from public, anon, authenticated, service_role;
create trigger nest_player_profile_created
    after insert on auth.users
    for each row execute function nest_private.create_player_profile();

-- SECURITY DEFINER isolated in non-exposed schema, no user-id argument.
-- Own authenticated identity must be a verified email user. This avoids
-- trusting raw_user_meta_data or stale/unverified claims.
create function nest_private.has_verified_email()
returns boolean
language sql stable security definer
set search_path = ''
as $$
    select exists (
        select 1 from auth.users
        where id = (select auth.uid())
          and email_confirmed_at is not null
          and coalesce(is_anonymous, false) = false
    );
$$;
revoke all on function nest_private.has_verified_email() from public, anon, authenticated, service_role;
grant execute on function nest_private.has_verified_email() to authenticated;
create policy player_profile_self_verified_read on public.player_profiles
    for select to authenticated
    using ((select auth.uid()) = id and (select nest_private.has_verified_email()));

-- Private schema must remain absent from Data API exposed schemas.
-- Append-only server ledger contracts. No public result-submission function.
-- A future trusted match/purchase service must validate authoritative events
-- and update ledger + balance atomically inside its own transaction.
create table nest_private.economy_events (
    event_id uuid primary key default gen_random_uuid(),
    player_id uuid not null references public.player_profiles(id) on delete cascade,
    source_kind text not null check (source_kind in ('verified_match','verified_purchase','earned_spend','refund','admin_adjustment')),
    source_id text not null check (length(source_id) between 1 and 256),
    xp_delta bigint not null default 0 check (xp_delta >= 0),
    nectar_delta bigint not null default 0,
    created_at timestamptz not null default now(),
    unique(player_id, source_kind, source_id),
    check (xp_delta <> 0 or nectar_delta <> 0)
);
alter table nest_private.economy_events enable row level security;
revoke all on nest_private.economy_events from public, anon, authenticated, service_role;
grant select, insert on nest_private.economy_events to service_role;

-- Receipt-verification record for future paid items. Store hashes/identifiers,
-- never raw card details or payment credentials. No client insert/select.
create table nest_private.verified_purchases (
    purchase_id uuid primary key default gen_random_uuid(),
    player_id uuid not null references public.player_profiles(id) on delete cascade,
    provider text not null check (provider in ('apple','google','steam','other')),
    provider_transaction_id text not null check (length(provider_transaction_id) between 1 and 256),
    product_id text not null check (length(product_id) between 1 and 256),
    receipt_digest text not null check (receipt_digest ~ '^[a-f0-9]{64}$'),
    verified_at timestamptz not null default now(),
    unique(provider, provider_transaction_id)
);
create index verified_purchases_player_id_idx on nest_private.verified_purchases(player_id);
alter table nest_private.verified_purchases enable row level security;
revoke all on nest_private.verified_purchases from public, anon, authenticated, service_role;
grant select, insert on nest_private.verified_purchases to service_role;
