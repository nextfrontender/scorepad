create schema if not exists private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;

create table public.clubs (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(trim(name)) > 0),
  created_at timestamptz not null default now(),
  unique (id)
);

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null default '',
  created_at timestamptz not null default now()
);

create table public.club_memberships (
  club_id uuid not null references public.clubs (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  role text not null check (role in ('owner', 'admin', 'scorer', 'member')),
  created_at timestamptz not null default now(),
  primary key (club_id, user_id)
);

create table public.teams (
  id uuid primary key default gen_random_uuid(),
  club_id uuid not null references public.clubs (id) on delete cascade,
  name text not null check (length(trim(name)) > 0),
  short_name text not null default '',
  logo_url text not null default '',
  created_at timestamptz not null default now(),
  unique (id, club_id),
  unique (club_id, name)
);

create table public.players (
  id uuid primary key default gen_random_uuid(),
  club_id uuid not null references public.clubs (id) on delete cascade,
  team_id uuid,
  name text not null check (length(trim(name)) > 0),
  initials text not null default '',
  number integer check (number is null or number >= 0),
  role text not null default 'All-rounder',
  bio text not null default '',
  full_bio text not null default '',
  photo_url text not null default '',
  created_at timestamptz not null default now(),
  unique (id, club_id),
  foreign key (team_id, club_id)
    references public.teams (id, club_id) on delete set null (team_id)
);
create index players_club_team_idx on public.players (club_id, team_id);

create table public.series (
  id uuid primary key default gen_random_uuid(),
  club_id uuid not null references public.clubs (id) on delete cascade,
  name text not null check (length(trim(name)) > 0),
  total_matches integer not null check (total_matches > 0),
  matches_played integer not null default 0
    check (matches_played >= 0 and matches_played <= total_matches),
  host_team_id uuid,
  opponent_team_id uuid,
  created_at timestamptz not null default now(),
  unique (id, club_id),
  foreign key (host_team_id, club_id)
    references public.teams (id, club_id) on delete set null (host_team_id),
  foreign key (opponent_team_id, club_id)
    references public.teams (id, club_id) on delete set null (opponent_team_id)
);

create table public.fixtures (
  id uuid primary key default gen_random_uuid(),
  club_id uuid not null references public.clubs (id) on delete cascade,
  series_id uuid,
  opponent text not null check (length(trim(opponent)) > 0),
  home_team_name text not null default 'Fearless Falcons',
  home_team_id uuid,
  opponent_team_id uuid,
  venue text not null default '',
  match_date text not null default '',
  start_time text not null default '',
  competition text not null default 'Friendly',
  is_home boolean not null default true,
  result text,
  falcons_score text,
  opponent_score text,
  man_of_the_match text,
  created_at timestamptz not null default now(),
  unique (id, club_id),
  foreign key (series_id, club_id)
    references public.series (id, club_id) on delete set null (series_id),
  foreign key (home_team_id, club_id)
    references public.teams (id, club_id) on delete set null (home_team_id),
  foreign key (opponent_team_id, club_id)
    references public.teams (id, club_id) on delete set null (opponent_team_id)
);
create index fixtures_club_date_idx on public.fixtures (club_id, match_date);
create index fixtures_club_series_idx on public.fixtures (club_id, series_id);

create table public.matches (
  id uuid primary key default gen_random_uuid(),
  club_id uuid not null references public.clubs (id) on delete cascade,
  fixture_id uuid,
  series_id uuid,
  title text not null default 'Match',
  home_team_name text not null,
  opponent_name text not null,
  home_team_id uuid,
  opponent_team_id uuid,
  status text not null default 'setup'
    check (status in ('setup', 'live', 'paused', 'completed', 'abandoned')),
  format text not null default 'custom'
    check (format in ('test', 'odi', 't20', 'custom')),
  venue text not null default '',
  match_date text not null default '',
  start_time text not null default '',
  competition text not null default 'Friendly',
  is_home boolean not null default true,
  revision integer not null default 0 check (revision >= 0),
  state jsonb not null default '{}'::jsonb,
  created_by uuid not null references auth.users (id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, club_id),
  foreign key (fixture_id, club_id)
    references public.fixtures (id, club_id) on delete set null (fixture_id),
  foreign key (series_id, club_id)
    references public.series (id, club_id) on delete set null (series_id),
  foreign key (home_team_id, club_id)
    references public.teams (id, club_id) on delete set null (home_team_id),
  foreign key (opponent_team_id, club_id)
    references public.teams (id, club_id) on delete set null (opponent_team_id)
);
create index matches_club_status_updated_idx
  on public.matches (club_id, status, updated_at desc);

create table public.innings (
  id uuid primary key default gen_random_uuid(),
  club_id uuid not null references public.clubs (id) on delete cascade,
  match_id uuid not null,
  innings_number integer not null check (innings_number > 0),
  batting_team_id uuid,
  bowling_team_id uuid,
  runs integer not null default 0 check (runs >= 0),
  wickets integer not null default 0 check (wickets >= 0),
  valid_balls integer not null default 0 check (valid_balls >= 0),
  is_complete boolean not null default false,
  end_reason text,
  state jsonb not null default '{}'::jsonb,
  unique (match_id, innings_number),
  unique (id, club_id),
  foreign key (match_id, club_id)
    references public.matches (id, club_id) on delete cascade,
  foreign key (batting_team_id, club_id)
    references public.teams (id, club_id) on delete set null (batting_team_id),
  foreign key (bowling_team_id, club_id)
    references public.teams (id, club_id) on delete set null (bowling_team_id)
);
create index innings_club_match_idx on public.innings (club_id, match_id);

create table public.match_events (
  id uuid primary key default gen_random_uuid(),
  club_id uuid not null references public.clubs (id) on delete cascade,
  match_id uuid not null,
  revision integer not null check (revision > 0),
  innings_number integer,
  event_type text not null check (length(trim(event_type)) > 0),
  payload jsonb not null,
  actor_id uuid not null references auth.users (id),
  created_at timestamptz not null default now(),
  unique (match_id, revision),
  foreign key (match_id, club_id)
    references public.matches (id, club_id) on delete cascade
);
create index match_events_club_match_revision_idx
  on public.match_events (club_id, match_id, revision);

create or replace function private.is_club_member(target_club_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.club_memberships membership
    where membership.club_id = target_club_id
      and membership.user_id = (select auth.uid())
  );
$$;

create or replace function private.has_club_role(
  target_club_id uuid,
  allowed_roles text[]
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.club_memberships membership
    where membership.club_id = target_club_id
      and membership.user_id = (select auth.uid())
      and membership.role = any (allowed_roles)
  );
$$;

create or replace function public.append_match_event(
  target_match_id uuid,
  expected_revision integer,
  target_innings_number integer,
  event_name text,
  event_payload jsonb,
  next_state jsonb,
  next_status text default null
)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  match_club_id uuid;
  current_revision integer;
  current_status text;
  resolved_status text;
  new_revision integer;
  acting_user_id uuid := (select auth.uid());
begin
  if acting_user_id is null then
    raise exception 'Authentication is required'
      using errcode = '42501';
  end if;

  select m.club_id, m.revision, m.status
    into match_club_id, current_revision, current_status
  from public.matches m
  where m.id = target_match_id
  for update;

  if not found then
    raise exception 'Match not found'
      using errcode = 'P0002';
  end if;

  if not private.has_club_role(
    match_club_id,
    array['owner', 'admin', 'scorer']
  ) then
    raise exception 'Scorer permission is required'
      using errcode = '42501';
  end if;

  if expected_revision is null or expected_revision <> current_revision then
    raise exception 'Match revision conflict: expected %, current %',
      expected_revision, current_revision
      using errcode = '40001';
  end if;

  if current_status in ('completed', 'abandoned') then
    raise exception 'Cannot append events to a closed match'
      using errcode = '22023';
  end if;

  resolved_status := coalesce(next_status, current_status);
  if resolved_status not in ('setup', 'live', 'paused', 'completed', 'abandoned') then
    raise exception 'Invalid match status'
      using errcode = '22023';
  end if;
  if event_name is null or length(trim(event_name)) = 0
      or event_payload is null
      or next_state is null
      or jsonb_typeof(next_state) <> 'object'
      or (target_innings_number is not null and target_innings_number <= 0) then
    raise exception 'Invalid match event'
      using errcode = '22023';
  end if;

  new_revision := current_revision + 1;
  insert into public.match_events (
    club_id,
    match_id,
    revision,
    innings_number,
    event_type,
    payload,
    actor_id
  )
  values (
    match_club_id,
    target_match_id,
    new_revision,
    target_innings_number,
    event_name,
    event_payload,
    acting_user_id
  );

  update public.matches
  set revision = new_revision,
      state = next_state,
      status = resolved_status
  where id = target_match_id;

  return new_revision;
end;
$$;

revoke all on function private.is_club_member(uuid) from public, anon;
revoke all on function private.has_club_role(uuid, text[]) from public, anon;
revoke all on function public.append_match_event(
  uuid, integer, integer, text, jsonb, jsonb, text
) from public, anon;
grant execute on function private.is_club_member(uuid) to authenticated;
grant execute on function private.has_club_role(uuid, text[]) to authenticated;
grant execute on function public.append_match_event(
  uuid, integer, integer, text, jsonb, jsonb, text
) to authenticated;

create or replace function private.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;
revoke all on function private.set_updated_at() from public, anon, authenticated;

create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'display_name', '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;
revoke all on function public.handle_new_auth_user() from public, anon, authenticated;

create trigger auth_user_profile_created
  after insert on auth.users
  for each row execute function public.handle_new_auth_user();
create trigger matches_set_updated_at
  before update on public.matches
  for each row execute function private.set_updated_at();

alter table public.clubs enable row level security;
alter table public.profiles enable row level security;
alter table public.club_memberships enable row level security;
alter table public.teams enable row level security;
alter table public.players enable row level security;
alter table public.series enable row level security;
alter table public.fixtures enable row level security;
alter table public.matches enable row level security;
alter table public.innings enable row level security;
alter table public.match_events enable row level security;

create policy clubs_read_member
  on public.clubs for select to authenticated
  using (private.is_club_member(id));

create policy profiles_read_self
  on public.profiles for select to authenticated
  using (id = (select auth.uid()));
create policy profiles_update_self
  on public.profiles for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

create policy memberships_read_club
  on public.club_memberships for select to authenticated
  using (private.is_club_member(club_id));
create policy memberships_insert_admin
  on public.club_memberships for insert to authenticated
  with check (
    role <> 'owner'
    and private.has_club_role(club_id, array['owner', 'admin'])
  );
create policy memberships_update_admin
  on public.club_memberships for update to authenticated
  using (private.has_club_role(club_id, array['owner', 'admin']))
  with check (
    role <> 'owner'
    and private.has_club_role(club_id, array['owner', 'admin'])
  );
create policy memberships_delete_admin
  on public.club_memberships for delete to authenticated
  using (
    user_id <> (select auth.uid())
    and private.has_club_role(club_id, array['owner', 'admin'])
  );

create policy teams_read_member
  on public.teams for select to authenticated
  using (private.is_club_member(club_id));
create policy teams_manage_admin
  on public.teams for all to authenticated
  using (private.has_club_role(club_id, array['owner', 'admin']))
  with check (private.has_club_role(club_id, array['owner', 'admin']));

create policy players_read_member
  on public.players for select to authenticated
  using (private.is_club_member(club_id));
create policy players_manage_admin
  on public.players for all to authenticated
  using (private.has_club_role(club_id, array['owner', 'admin']))
  with check (private.has_club_role(club_id, array['owner', 'admin']));

create policy series_read_member
  on public.series for select to authenticated
  using (private.is_club_member(club_id));
create policy series_manage_admin
  on public.series for all to authenticated
  using (private.has_club_role(club_id, array['owner', 'admin']))
  with check (private.has_club_role(club_id, array['owner', 'admin']));

create policy fixtures_read_member
  on public.fixtures for select to authenticated
  using (private.is_club_member(club_id));
create policy fixtures_manage_admin
  on public.fixtures for all to authenticated
  using (private.has_club_role(club_id, array['owner', 'admin']))
  with check (private.has_club_role(club_id, array['owner', 'admin']));

create policy matches_read_member
  on public.matches for select to authenticated
  using (private.is_club_member(club_id));
create policy matches_insert_scorer
  on public.matches for insert to authenticated
  with check (
    created_by = (select auth.uid())
    and status = 'setup'
    and revision = 0
    and state = '{}'::jsonb
    and private.has_club_role(club_id, array['owner', 'admin', 'scorer'])
  );

create policy innings_read_member
  on public.innings for select to authenticated
  using (private.is_club_member(club_id));

create policy match_events_read_member
  on public.match_events for select to authenticated
  using (private.is_club_member(club_id));

grant select on public.clubs, public.profiles, public.club_memberships,
  public.teams, public.players, public.series, public.fixtures,
  public.matches, public.innings, public.match_events to authenticated;
grant update on public.profiles to authenticated;
grant insert, update, delete on public.club_memberships, public.teams,
  public.players, public.series, public.fixtures to authenticated;
grant insert on public.matches to authenticated;
