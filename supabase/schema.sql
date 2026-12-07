-- Purecold Darts League shared database
-- Run in the Supabase SQL editor. Public signup is open, but only admins can alter fixtures/results.

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null unique,
  role text not null default 'player' check (role in ('player','admin')),
  created_at timestamptz not null default now()
);

create table if not exists public.seasons (
  id uuid primary key default gen_random_uuid(),
  year integer not null unique,
  start_date date not null,
  end_date date not null,
  restart_date date,
  status text not null default 'active' check (status in ('active','closed')),
  closed_at timestamptz
);

create table if not exists public.sessions (
  id uuid primary key default gen_random_uuid(),
  season_id uuid not null references public.seasons(id) on delete cascade,
  session_date date not null,
  match_type text not null check (match_type in ('301','Killer')),
  slot text not null check (slot in ('Break','Lunch','All together')),
  status text not null default 'scheduled' check (status in ('scheduled','played','cancelled')),
  unique (season_id, session_date, match_type, slot)
);

create table if not exists public.fixtures (
  id uuid primary key default gen_random_uuid(),
  session_id uuid not null references public.sessions(id),
  player_one uuid not null references public.profiles(id),
  player_two uuid not null references public.profiles(id),
  status text not null default 'scheduled' check (status in ('scheduled','played','cancelled')),
  score_one integer,
  score_two integer,
  one_eighties_one integer not null default 0 check (one_eighties_one >= 0),
  one_eighties_two integer not null default 0 check (one_eighties_two >= 0),
  created_by uuid references public.profiles(id),
  recorded_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  played_at timestamptz,
  check (player_one <> player_two),
  check ((status <> 'played') or (score_one is not null and score_two is not null and score_one <> score_two))
);

create table if not exists public.swap_requests (
  id uuid primary key default gen_random_uuid(),
  fixture_id uuid not null references public.fixtures(id) on delete cascade,
  requested_by uuid not null references public.profiles(id),
  replaced_player uuid not null references public.profiles(id),
  replacement_player uuid not null references public.profiles(id),
  status text not null default 'pending' check (status in ('pending','accepted','declined','cancelled')),
  requested_at timestamptz not null default now(),
  decided_at timestamptz,
  check (replaced_player <> replacement_player)
);

create unique index if not exists one_pending_swap_per_fixture on public.swap_requests(fixture_id) where status = 'pending';

create table if not exists public.killer_results (
  id uuid primary key default gen_random_uuid(),
  session_id uuid not null unique references public.sessions(id),
  winner uuid not null references public.profiles(id),
  recorded_by uuid references public.profiles(id),
  recorded_at timestamptz not null default now()
);

create or replace function public.is_league_admin()
returns boolean language sql stable security definer set search_path = public
as $$ select exists (select 1 from public.profiles where id = auth.uid() and role = 'admin') $$;

create or replace function public.guard_profile_role()
returns trigger language plpgsql set search_path = public
as $$
begin
  if new.role is distinct from old.role and not public.is_league_admin() and current_user not in ('postgres','supabase_admin','service_role') then
    raise exception 'Only a league admin can change player roles';
  end if;
  return new;
end;
$$;
drop trigger if exists profiles_guard_role on public.profiles;
create trigger profiles_guard_role before update on public.profiles
for each row execute function public.guard_profile_role();

create or replace function public.apply_accepted_swap()
returns trigger language plpgsql security definer set search_path = public
as $$
begin
  if new.fixture_id is distinct from old.fixture_id
     or new.requested_by is distinct from old.requested_by
     or new.replaced_player is distinct from old.replaced_player
     or new.replacement_player is distinct from old.replacement_player then
    raise exception 'Swap request participants and fixture cannot be changed';
  end if;
  if new.status not in ('accepted','declined') then
    raise exception 'Only accept or decline is allowed for a pending swap';
  end if;
  if new.status = 'accepted' and old.status = 'pending' then
    if auth.uid() <> new.replacement_player then
      raise exception 'Only the invited replacement player can accept this swap';
    end if;
    update public.fixtures
      set player_one = case when player_one = new.replaced_player then new.replacement_player else player_one end,
          player_two = case when player_two = new.replaced_player then new.replacement_player else player_two end
      where id = new.fixture_id and status = 'scheduled'
        and (player_one = new.replaced_player or player_two = new.replaced_player)
        and player_one <> new.replacement_player and player_two <> new.replacement_player;
    if not found then raise exception 'Fixture changed or is no longer eligible for this swap'; end if;
    new.decided_at = now();
  elsif new.status in ('declined','cancelled') and old.status = 'pending' then
    new.decided_at = now();
  end if;
  return new;
end;
$$;
drop trigger if exists swap_requests_apply on public.swap_requests;
create trigger swap_requests_apply before update on public.swap_requests
for each row execute function public.apply_accepted_swap();

alter table public.profiles enable row level security;
alter table public.seasons enable row level security;
alter table public.sessions enable row level security;
alter table public.fixtures enable row level security;
alter table public.swap_requests enable row level security;
alter table public.killer_results enable row level security;

drop policy if exists "Profiles are visible to league members" on public.profiles;
create policy "Profiles are visible to league members" on public.profiles for select using (true);
drop policy if exists "Players create their own profile" on public.profiles;
create policy "Players create their own profile" on public.profiles for insert to authenticated with check (id = auth.uid() and role = 'player');
drop policy if exists "Players update their own profile" on public.profiles;
create policy "Players update their own profile" on public.profiles for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

drop policy if exists "Seasons are public to read" on public.seasons;
create policy "Seasons are public to read" on public.seasons for select using (true);
drop policy if exists "Admins manage seasons" on public.seasons;
create policy "Admins manage seasons" on public.seasons for all to authenticated using (public.is_league_admin()) with check (public.is_league_admin());

drop policy if exists "Sessions are public to read" on public.sessions;
create policy "Sessions are public to read" on public.sessions for select using (true);
drop policy if exists "Admins manage sessions" on public.sessions;
create policy "Admins manage sessions" on public.sessions for all to authenticated using (public.is_league_admin()) with check (public.is_league_admin());

drop policy if exists "Fixtures are public to read" on public.fixtures;
create policy "Fixtures are public to read" on public.fixtures for select using (true);
drop policy if exists "Admins manage fixtures" on public.fixtures;
create policy "Admins manage fixtures" on public.fixtures for all to authenticated using (public.is_league_admin()) with check (public.is_league_admin());

drop policy if exists "Swap requests are public to read" on public.swap_requests;
create policy "Swap requests are public to read" on public.swap_requests for select using (true);
drop policy if exists "Players request swaps" on public.swap_requests;
create policy "Players request swaps" on public.swap_requests for insert to authenticated
with check (
  requested_by = auth.uid()
  and requested_by = replaced_player
  and exists (
    select 1 from public.fixtures f
    where f.id = fixture_id and f.status = 'scheduled'
      and (f.player_one = replaced_player or f.player_two = replaced_player)
      and f.player_one <> replacement_player and f.player_two <> replacement_player
  )
);
drop policy if exists "Invited player responds to swap" on public.swap_requests;
create policy "Invited player responds to swap" on public.swap_requests for update to authenticated
using (replacement_player = auth.uid() and status = 'pending')
with check (replacement_player = auth.uid() and status in ('accepted','declined'));

drop policy if exists "Killer results are public to read" on public.killer_results;
create policy "Killer results are public to read" on public.killer_results for select using (true);
drop policy if exists "Admins manage Killer results" on public.killer_results;
create policy "Admins manage Killer results" on public.killer_results for all to authenticated using (public.is_league_admin()) with check (public.is_league_admin());

-- After a player signs up, create their public player card.
create or replace function public.create_player_profile()
returns trigger language plpgsql security definer set search_path = public
as $$
declare chosen_name text;
begin
  chosen_name := nullif(trim(new.raw_user_meta_data ->> 'display_name'), '');
  if chosen_name is null then chosen_name := 'Player-' || left(new.id::text, 8); end if;
  insert into public.profiles(id, display_name) values (new.id, chosen_name)
  on conflict (id) do nothing;
  return new;
end;
$$;
drop trigger if exists on_auth_user_created_profile on auth.users;
create trigger on_auth_user_created_profile after insert on auth.users
for each row execute function public.create_player_profile();

grant usage on schema public to anon, authenticated;
grant select on public.profiles, public.seasons, public.sessions, public.fixtures, public.swap_requests, public.killer_results to anon, authenticated;
grant insert, update on public.profiles to authenticated;
grant insert, update on public.swap_requests to authenticated;
grant all on public.seasons, public.sessions, public.fixtures, public.killer_results to authenticated;


-- Seed the agreed 2027 season and weekly session calendar.
insert into public.seasons(year, start_date, end_date, status)
values (2027, date '2027-01-04', date '2027-12-24', 'active')
on conflict (year) do nothing;

insert into public.sessions(season_id, session_date, match_type, slot)
select s.id, days.session_date::date, '301', slots.slot
from public.seasons s
cross join generate_series(date '2027-01-04', date '2027-12-24', interval '1 day') as days(session_date)
cross join (values ('Break'), ('Lunch')) as slots(slot)
where s.year = 2027
  and extract(isodow from days.session_date) in (1,2,3,5)
on conflict (season_id, session_date, match_type, slot) do nothing;

insert into public.sessions(season_id, session_date, match_type, slot)
select s.id, days.session_date::date, 'Killer', 'All together'
from public.seasons s
cross join generate_series(date '2027-01-04', date '2027-12-24', interval '1 day') as days(session_date)
where s.year = 2027
  and extract(isodow from days.session_date) = 4
on conflict (season_id, session_date, match_type, slot) do nothing;
