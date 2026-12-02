-- Usool MVP tables (PRD §5.3). Forward-only.
--
-- Access model: RLS is enabled on every table. There are NO policies for `anon` or `authenticated`, and their
-- table privileges are revoked, so the Supabase Data API (PostgREST) can reach nothing. The only way in is the
-- API server's own role, `usool_api`, which gets exactly the grants and policies the routes need.
-- Nothing here stores who a user is: no user id, no IP, no device id.

-- ---------------------------------------------------------------------------------------------------------
-- Server role. NOLOGIN here because a migration must not hold a password; deployment runs
--   ALTER ROLE usool_api LOGIN PASSWORD '<from the host secret store>';
-- ---------------------------------------------------------------------------------------------------------
do $$
begin
  if not exists (select 1 from pg_roles where rolname = 'usool_api') then
    create role usool_api nologin noinherit nobypassrls;
  end if;
end
$$;

-- Lets the migration owner `SET ROLE usool_api` to prove the grants in tests (API-8). Gives usool_api nothing.
grant usool_api to postgres;

grant usage on schema public to usool_api;

-- Tables created later by this role must not silently become reachable through the Data API.
alter default privileges in schema public revoke all on tables from anon, authenticated;
alter default privileges in schema public revoke all on sequences from anon, authenticated;
alter default privileges in schema public revoke all on functions from anon, authenticated;
-- PostgreSQL grants EXECUTE on new functions to PUBLIC by default, and PostgREST exposes them as RPC.
alter default privileges revoke execute on functions from public;  -- global: per-schema defaults only add to it

-- ---------------------------------------------------------------------------------------------------------
-- cache_prayer_times: response cache for islamicapi.com, reached through /prayer-times
-- ---------------------------------------------------------------------------------------------------------
create table public.cache_prayer_times (
  area_key   text        not null,                       -- lat/lon rounded to 2 dp, e.g. '43.65,-79.38'
  date       date        not null,
  method     smallint    not null,
  school     smallint    not null check (school in (1, 2)),
  payload    jsonb       not null,
  fetched_at timestamptz not null default now(),
  primary key (area_key, date, method, school)
);

-- ---------------------------------------------------------------------------------------------------------
-- cache_api: nisab, fasting and other cached calls
-- ---------------------------------------------------------------------------------------------------------
create table public.cache_api (
  endpoint    text        not null,
  params_hash text        not null,
  payload     jsonb       not null,
  fetched_at  timestamptz not null default now(),
  ttl_s       integer     not null check (ttl_s > 0),
  primary key (endpoint, params_hash)
);

-- ---------------------------------------------------------------------------------------------------------
-- partner_orgs: Circle -> Near you, reached through /directory (active rows verified within 12 months)
-- ---------------------------------------------------------------------------------------------------------
create table public.partner_orgs (
  id                uuid             primary key default gen_random_uuid(),
  slug              text             not null unique,
  name              text             not null,
  type              text             not null check (type in ('masjid', 'org', 'circle')),
  city              text             not null,
  lat               double precision not null check (lat between -90 and 90),
  lon               double precision not null check (lon between -180 and 180),
  jumuah            jsonb,
  new_muslim_circle jsonb,
  contact_url       text,
  schools           text[]           not null default '{}',
  verified_at       date             not null,
  active            boolean          not null default true
);

-- ---------------------------------------------------------------------------------------------------------
-- content_reports: "Report an issue with this lesson", reached through POST /report-content.
-- No user id and no IP column, by design.
-- ---------------------------------------------------------------------------------------------------------
create table public.content_reports (
  id              uuid        primary key default gen_random_uuid(),
  lesson_id       text        not null,
  block_id        text        not null,
  content_version text        not null,
  message         text        not null check (char_length(message) between 1 and 1000),
  app_version     text        not null,
  created_at      timestamptz not null default now()
);

-- ---------------------------------------------------------------------------------------------------------
-- app_config: min_supported_version, content_version, kill switches, reached through /config
-- ---------------------------------------------------------------------------------------------------------
create table public.app_config (
  key   text  primary key,
  value jsonb not null
);

-- ---------------------------------------------------------------------------------------------------------
-- RLS on, every table. Privileges revoked from the Data API roles, explicit grants to the server role only.
-- ---------------------------------------------------------------------------------------------------------
alter table public.cache_prayer_times enable row level security;
alter table public.cache_api          enable row level security;
alter table public.partner_orgs       enable row level security;
alter table public.content_reports    enable row level security;
alter table public.app_config         enable row level security;

revoke all on table public.cache_prayer_times from public, anon, authenticated;
revoke all on table public.cache_api          from public, anon, authenticated;
revoke all on table public.partner_orgs       from public, anon, authenticated;
revoke all on table public.content_reports    from public, anon, authenticated;
revoke all on table public.app_config         from public, anon, authenticated;

-- The routes read and fill the caches (never delete; expiry is by ttl).
grant select, insert, update on public.cache_prayer_times to usool_api;
grant select, insert, update on public.cache_api          to usool_api;
-- /directory and /config only read. Rows are maintained by the founder through migrations or the dashboard.
grant select on public.partner_orgs to usool_api;
grant select on public.app_config   to usool_api;
-- /report-content only inserts. The server can never read reports back through its own role.
grant insert on public.content_reports to usool_api;

create policy usool_api_select on public.cache_prayer_times for select to usool_api using (true);
create policy usool_api_insert on public.cache_prayer_times for insert to usool_api with check (true);
create policy usool_api_update on public.cache_prayer_times for update to usool_api using (true) with check (true);

create policy usool_api_select on public.cache_api for select to usool_api using (true);
create policy usool_api_insert on public.cache_api for insert to usool_api with check (true);
create policy usool_api_update on public.cache_api for update to usool_api using (true) with check (true);

create policy usool_api_select on public.partner_orgs for select to usool_api using (true);
create policy usool_api_select on public.app_config   for select to usool_api using (true);
create policy usool_api_insert on public.content_reports for insert to usool_api with check (true);
