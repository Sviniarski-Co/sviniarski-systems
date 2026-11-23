-- Sviniarski Systems — faza 4: pokoje, sceny, domownicy, dom demonstracyjny.

-- ───────────────────────── Dostawca „demo” ─────────────────────────
-- Przykładowe urządzenia, aby wypróbować aplikację bez własnej instalacji.
alter type public.integration_provider add value if not exists 'demo';

-- ───────────────────────── Profile domowników ─────────────────────────
alter table public.profiles add column if not exists email text;
update public.profiles p set email = u.email from auth.users u where u.id = p.id and p.email is null;

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
declare new_home uuid;
begin
  insert into profiles (id, display_name, email, locale)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'display_name', split_part(new.email, '@', 1)),
    new.email,
    coalesce(new.raw_user_meta_data ->> 'locale', 'pl')
  );

  insert into homes (name, created_by) values ('Mój dom', new.id) returning id into new_home;
  insert into home_members (home_id, user_id, role) values (new_home, new.id, 'owner');
  return new;
end $$;

-- Czy zalogowany użytkownik dzieli jakiś dom z użytkownikiem `other`.
create or replace function public.shares_home(other uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from home_members a join home_members b on a.home_id = b.home_id
    where a.user_id = auth.uid() and b.user_id = other
  );
$$;

create policy "co-members read profiles" on public.profiles
  for select using (public.shares_home(id));

-- ───────────────────────── Członkostwo ─────────────────────────
-- Zastępujemy ogólną politykę dokładniejszymi:
--  * nowych członków dodaje wyłącznie accept_invite() (security definer),
--  * administrator zmienia role i usuwa członków, ale nigdy właściciela,
--  * każdy (poza właścicielem) może sam opuścić dom.
drop policy if exists "admins manage membership" on public.home_members;

create policy "admins update roles" on public.home_members
  for update using (public.is_home_admin(home_id) and role <> 'owner')
  with check (public.is_home_admin(home_id) and role <> 'owner');

create policy "admins remove members" on public.home_members
  for delete using (public.is_home_admin(home_id) and role <> 'owner');

create policy "leave home" on public.home_members
  for delete using (user_id = auth.uid() and role <> 'owner');

revoke insert on public.home_members from authenticated;

-- ───────────────────────── Zaproszenia ─────────────────────────
-- Administrator tworzy kod, przekazuje go domownikowi (SMS, komunikator),
-- a ten wpisuje go w aplikacji. Kod ważny 7 dni, jednorazowy.
create table public.home_invites (
  id uuid primary key default gen_random_uuid(),
  home_id uuid not null references public.homes (id) on delete cascade,
  code text not null unique
    default upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 10)),
  role public.home_role not null default 'member' check (role <> 'owner'),
  created_by uuid references auth.users (id) default auth.uid(),
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default now() + interval '7 days',
  accepted_by uuid references auth.users (id),
  accepted_at timestamptz
);
create index on public.home_invites (home_id);

alter table public.home_invites enable row level security;

create policy "admins read invites" on public.home_invites
  for select using (public.is_home_admin(home_id));
create policy "admins create invites" on public.home_invites
  for insert with check (public.is_home_admin(home_id));
create policy "admins delete invites" on public.home_invites
  for delete using (public.is_home_admin(home_id));

grant select, delete on public.home_invites to authenticated;
grant insert (home_id, role) on public.home_invites to authenticated;
grant all on public.home_invites to service_role;

create or replace function public.accept_invite(p_code text)
returns uuid language plpgsql security definer set search_path = public as $$
declare inv home_invites%rowtype;
begin
  if auth.uid() is null then
    raise exception 'not_authenticated';
  end if;

  select * into inv from home_invites
  where code = upper(trim(p_code)) and accepted_at is null and expires_at > now()
  for update;
  if not found then
    raise exception 'invalid_invite';
  end if;

  insert into home_members (home_id, user_id, role)
  values (inv.home_id, auth.uid(), inv.role)
  on conflict (home_id, user_id) do nothing;

  update home_invites set accepted_by = auth.uid(), accepted_at = now() where id = inv.id;
  return inv.home_id;
end $$;

revoke execute on function public.accept_invite(text) from public, anon;
grant execute on function public.accept_invite(text) to authenticated;
grant execute on function public.shares_home(uuid) to authenticated;

-- ───────────────────────── Sceny ─────────────────────────
-- actions: [{"device_id": "...", "command": {"kind": "turn_on"}}, ...]
alter table public.scenes add column if not exists sort_order int not null default 0;

-- ───────────────────────── Realtime ─────────────────────────
alter publication supabase_realtime add table public.rooms, public.scenes, public.home_members;
