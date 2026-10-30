# Supabase setup

Apply migrations in `supabase/migrations/` to a new Supabase project before connecting the app. This initial schema is a local implementation artifact; it has not been applied to a hosted project.

## First club and owner

1. Disable public sign-ups in the Supabase Auth settings and create/invite the initial account.
2. In the SQL editor, create the club and add that account as its first owner. Replace the display name and UUID with the actual values:

```sql
with new_club as (
  insert into public.clubs (name)
  values ('Fearless Falcons')
  returning id
)
insert into public.club_memberships (club_id, user_id, role)
select id, '00000000-0000-0000-0000-000000000000'::uuid, 'owner'
from new_club;
```

3. Invite other users through the Supabase dashboard or a trusted server-side function. Assign `admin`, `scorer`, or `member` membership roles; never put a service-role key in the Flutter app.

## Initial access model

- Club members can read club/team/player/fixture/match/scorecard data.
- Owners and admins manage teams, players, series, fixtures, and memberships.
- Owners, admins, and scorers can create matches and append match events through the optimistic-revision RPC; direct client edits to the match snapshot and event history are not granted.
- Innings rows are read-only projections in this initial migration; typed scorecard persistence is part of the scoring integration phase.
- Match events have no client update/delete policy; corrections should be recorded as new events.
- A user without a club membership can authenticate but cannot access club data.

## Current migration boundary

The migration creates the initial schema and RLS policies. `append_match_event` locks a match, checks the caller's scorer role and expected revision, then atomically appends the adjudicated event and updates the JSONB state snapshot. It does not calculate cricket rules on the server; the scoring integration must use the domain engine and provide its resulting state. It does not seed demo content, enable/configure Auth providers, deploy to a project, or connect the Flutter screens. `matches.state`, `innings.state`, and `match_events.payload` are JSONB boundaries for the evolving scoring state; wire typed serialization and verify event/revision transactions before production use. Existing prototype data remains in local Dart collections until an explicit import/migration is built.

## Offline JSON store and sync status

The Flutter app now stores its active match snapshot and completed match results in `cricket_club_database.json` under the platform application-support directory. The store is versioned and tracks pending operations in a local outbox; see `docs/local-database.schema.json` and `docs/sample-local-match.json`. The transport interface is intentionally injectable, but there is not yet a production Supabase transport or automatic connectivity-triggered sync. Do not treat queued guest match records as remotely synced.

Guest scoring must remain usable without authentication. Do not grant unrestricted anonymous writes to club tables or match-event RPCs to make guest sync appear to work. A production guest upload path needs a separately designed server-side endpoint with validation, size/rate limits, and a retention policy. The local PDF export does not require network access.
