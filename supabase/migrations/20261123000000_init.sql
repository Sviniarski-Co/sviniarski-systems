-- Sviniarski Systems — schemat początkowy
-- Model: użytkownik → gospodarstwa (homes) z rolami → pokoje, urządzenia, sceny, automatyzacje.
-- Tokeny integracji (Supla/eWeLink) są w osobnej tabeli dostępnej WYŁĄCZNIE dla Huba (service role).

-- ───────────────────────── Typy ─────────────────────────
create type public.home_role as enum ('owner', 'admin', 'member', 'guest', 'child');
create type public.integration_provider as enum ('supla', 'ewelink');
create type public.integration_status as enum ('not_connected', 'connecting', 'connected', 'error');

-- ───────────────────────── Profile ─────────────────────────
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text,
  locale text not null default 'pl',
  created_at timestamptz not null default now()
);

-- ───────────────────────── Gospodarstwa ─────────────────────────
create table public.homes (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  created_by uuid not null references auth.users (id),
  created_at timestamptz not null default now()
);

create table public.home_members (
  home_id uuid not null references public.homes (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  role public.home_role not null default 'member',
  created_at timestamptz not null default now(),
  primary key (home_id, user_id)
);
create index on public.home_members (user_id);

-- Funkcje pomocnicze do RLS (security definer, aby uniknąć rekurencji polityk).
create or replace function public.is_home_member(h uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from home_members where home_id = h and user_id = auth.uid());
$$;

create or replace function public.is_home_admin(h uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from home_members
    where home_id = h and user_id = auth.uid() and role in ('owner', 'admin')
  );
$$;

-- ───────────────────────── Pokoje ─────────────────────────
create table public.rooms (
  id uuid primary key default gen_random_uuid(),
  home_id uuid not null references public.homes (id) on delete cascade,
  name text not null,
  icon text,
  sort_order int not null default 0,
  created_at timestamptz not null default now()
);
create index on public.rooms (home_id);

-- ───────────────────────── Integracje ─────────────────────────
-- Widoczny dla klienta status połączenia (bez sekretów).
create table public.integrations (
  id uuid primary key default gen_random_uuid(),
  home_id uuid not null references public.homes (id) on delete cascade,
  provider public.integration_provider not null,
  status public.integration_status not null default 'not_connected',
  account_label text,           -- np. e-mail konta Supla
  last_sync_at timestamptz,
  last_error text,
  connected_by uuid references auth.users (id),
  created_at timestamptz not null default now(),
  unique (home_id, provider)
);

-- Sekrety: tokeny OAuth zaszyfrowane przez Hub (AES-256-GCM, klucz tylko w Hubie).
-- Brak polityk RLS => dostęp tylko dla service role.
create table public.integration_credentials (
  integration_id uuid primary key references public.integrations (id) on delete cascade,
  ciphertext text not null,
  updated_at timestamptz not null default now()
);

-- ───────────────────────── Urządzenia ─────────────────────────
-- Ujednolicony model: każde urządzenie/kanał dowolnego dostawcy.
create table public.devices (
  id uuid primary key default gen_random_uuid(),
  home_id uuid not null references public.homes (id) on delete cascade,
  integration_id uuid not null references public.integrations (id) on delete cascade,
  provider public.integration_provider not null,
  external_id text not null,     -- id kanału Supli / deviceid eWeLink
  name text not null,
  type text not null,            -- light, socket, roller_shutter, thermometer...
  capabilities text[] not null default '{}',
  room_id uuid references public.rooms (id) on delete set null,
  is_favorite boolean not null default false,
  online boolean not null default false,
  state jsonb not null default '{}'::jsonb,
  state_updated_at timestamptz,
  created_at timestamptz not null default now(),
  unique (integration_id, external_id)
);
create index on public.devices (home_id);

-- ───────────────────────── Sceny i automatyzacje ─────────────────────────
create table public.scenes (
  id uuid primary key default gen_random_uuid(),
  home_id uuid not null references public.homes (id) on delete cascade,
  name text not null,
  icon text,
  actions jsonb not null default '[]'::jsonb,  -- [{device_id, command, params}]
  created_at timestamptz not null default now()
);

create table public.automations (
  id uuid primary key default gen_random_uuid(),
  home_id uuid not null references public.homes (id) on delete cascade,
  name text not null,
  enabled boolean not null default true,
  trigger jsonb not null,        -- {type: 'device_state'|'schedule', ...}
  conditions jsonb not null default '[]'::jsonb,
  actions jsonb not null default '[]'::jsonb,
  created_by uuid references auth.users (id),
  last_run_at timestamptz,
  created_at timestamptz not null default now()
);

-- ───────────────────────── Oś czasu ─────────────────────────
create table public.events (
  id bigint generated always as identity primary key,
  home_id uuid not null references public.homes (id) on delete cascade,
  device_id uuid references public.devices (id) on delete set null,
  kind text not null,            -- state_changed, command, automation_run, integration...
  payload jsonb not null default '{}'::jsonb,
  actor uuid references auth.users (id),
  created_at timestamptz not null default now()
);
create index on public.events (home_id, created_at desc);

-- ───────────────────────── RLS ─────────────────────────
alter table public.profiles enable row level security;
alter table public.homes enable row level security;
alter table public.home_members enable row level security;
alter table public.rooms enable row level security;
alter table public.integrations enable row level security;
alter table public.integration_credentials enable row level security;
alter table public.devices enable row level security;
alter table public.scenes enable row level security;
alter table public.automations enable row level security;
alter table public.events enable row level security;

create policy "own profile" on public.profiles
  for all using (id = auth.uid()) with check (id = auth.uid());

create policy "members read home" on public.homes
  for select using (public.is_home_member(id));
create policy "admins update home" on public.homes
  for update using (public.is_home_admin(id));

create policy "members read membership" on public.home_members
  for select using (public.is_home_member(home_id));
create policy "admins manage membership" on public.home_members
  for all using (public.is_home_admin(home_id)) with check (public.is_home_admin(home_id));

-- Członkowie czytają; administratorzy zarządzają.
do $$
declare t text;
begin
  foreach t in array array['rooms', 'scenes', 'automations'] loop
    execute format('create policy "members read" on public.%I for select using (public.is_home_member(home_id))', t);
    execute format('create policy "admins write" on public.%I for all using (public.is_home_admin(home_id)) with check (public.is_home_admin(home_id))', t);
  end loop;
end $$;

-- Urządzenia i integracje zapisuje Hub (service role); członkowie tylko czytają.
-- Administratorzy mogą zmieniać nazwę/pokój/ulubione urządzenia.
create policy "members read" on public.integrations
  for select using (public.is_home_member(home_id));
create policy "members read" on public.devices
  for select using (public.is_home_member(home_id));
create policy "admins organize" on public.devices
  for update using (public.is_home_admin(home_id)) with check (public.is_home_admin(home_id));
create policy "members read" on public.events
  for select using (public.is_home_member(home_id));

-- ───────────────────────── Uprawnienia (GRANT) ─────────────────────────
-- Jawne uprawnienia zamiast automatycznych: projekt ma wyłączone
-- „Grant API access to new tables automatically”. Najpierw czyścimy
-- ewentualne domyślne uprawnienia, potem dajemy tylko to, czego potrzeba.
-- RLS i tak filtruje wiersze; GRANT decyduje, jakie operacje w ogóle wolno.
revoke all on all tables in schema public from anon, authenticated;
grant usage on schema public to anon, authenticated, service_role;

-- Niezalogowani (anon) nie mają dostępu do żadnej tabeli.

-- Zalogowani: odczyt danych swoich domów (wiersze filtruje RLS).
grant select on public.profiles, public.homes, public.home_members, public.rooms,
  public.integrations, public.devices, public.scenes, public.automations, public.events
  to authenticated;
grant insert, update on public.profiles to authenticated;
grant update on public.homes to authenticated;
grant insert, update, delete on public.home_members, public.rooms, public.scenes,
  public.automations to authenticated;
-- Urządzenia: klient może zmienić tylko nazwę, pokój i ulubione.
grant update (name, room_id, is_favorite) on public.devices to authenticated;
-- integration_credentials: celowo BRAK uprawnień dla klienta (tylko Hub).

-- Hub (service role) zarządza wszystkim.
grant all on all tables in schema public to service_role;
grant usage, select on all sequences in schema public to service_role;

grant execute on function public.is_home_member(uuid), public.is_home_admin(uuid)
  to authenticated;

-- ───────────────────────── Nowy użytkownik ─────────────────────────
-- Tworzy profil i domyślny dom „Mój dom”, w którym użytkownik jest właścicielem.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
declare new_home uuid;
begin
  insert into profiles (id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'display_name', split_part(new.email, '@', 1)));

  insert into homes (name, created_by) values ('Mój dom', new.id) returning id into new_home;
  insert into home_members (home_id, user_id, role) values (new_home, new.id, 'owner');
  return new;
end $$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ───────────────────────── Realtime ─────────────────────────
-- Zmiany stanu urządzeń trafiają na żywo do wszystkich zalogowanych urządzeń.
alter publication supabase_realtime add table public.devices, public.integrations, public.events;
