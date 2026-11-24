-- Sviniarski Systems — jedno konto = jeden e-mail, wiele sposobów logowania.
--
-- Supabase sam łączy logowanie przez Google / Facebook / Microsoft z kontem,
-- które ma ten sam (potwierdzony) adres e-mail. Żeby nikt nie wszedł na cudze
-- konto tylko dlatego, że ma ten adres u innej platformy, PIERWSZE logowanie
-- nową platformą do konta z hasłem trzeba potwierdzić hasłem tego konta.
-- Do tego czasu baza nie pokazuje ani nie zmienia żadnych danych (tak jak przy
-- 2FA) — a kod 2FA, jeśli jest włączony, i tak jest wymagany przy każdym logowaniu.

-- ───────────────────────── Połączenia do potwierdzenia ─────────────────────────

create table if not exists public.identity_links (
  identity_id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  provider text not null,
  created_at timestamptz not null default now(),
  confirmed_at timestamptz,
  failed_attempts int not null default 0,
  last_failed_at timestamptz
);
create index if not exists identity_links_pending on public.identity_links (user_id) where confirmed_at is null;

-- Tylko funkcje poniżej (security definer) czytają i zmieniają tę tabelę.
alter table public.identity_links enable row level security;
revoke all on public.identity_links from anon, authenticated;
-- Hub (klucz secret) sprawdza, czy połączenie czeka na hasło.
grant select on public.identity_links to service_role;

-- Czy konto ma hasło (konto założone przez Google/Facebook/Microsoft na początku go nie ma).
create or replace function public.account_has_password(p_user uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce((select u.encrypted_password from auth.users u where u.id = p_user), '') <> ''
$$;
revoke execute on function public.account_has_password(uuid) from public, anon, authenticated;

-- Nowy sposób logowania dołączony do konta, które ma hasło → czeka na potwierdzenie.
create or replace function public.handle_new_identity()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.provider <> 'email' and public.account_has_password(new.user_id) then
    insert into public.identity_links (identity_id, user_id, provider)
    values (new.id, new.user_id, new.provider)
    on conflict (identity_id) do nothing;
  end if;
  return new;
end $$;

drop trigger if exists on_auth_identity_created on auth.identities;
create trigger on_auth_identity_created
  after insert on auth.identities
  for each row execute function public.handle_new_identity();

-- Czy bieżąca sesja może korzystać z danych:
--  * sesja z hasłem — zawsze (to właściciel hasła),
--  * sesja z Google/Facebook/Microsoft — gdy żadne połączenie nie czeka na hasło.
create or replace function public.link_ok()
returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce(auth.jwt() -> 'amr', '[]'::jsonb) @> '[{"method": "password"}]'::jsonb
      or not exists (
        select 1 from public.identity_links l
        where l.user_id = auth.uid() and l.confirmed_at is null
      );
$$;
revoke execute on function public.link_ok() from public, anon;
grant execute on function public.link_ok() to authenticated;

-- Polityka RESTRYKCYJNA na każdej tabeli (jak przy 2FA): niczego nie poszerza.
do $$
declare t text;
begin
  for t in select tablename from pg_tables where schemaname = 'public' loop
    execute format('drop policy if exists "linking: confirmed with password" on public.%I', t);
    execute format(
      'create policy "linking: confirmed with password" on public.%I as restrictive for all '
      'to authenticated using (public.link_ok()) with check (public.link_ok())', t);
  end loop;
end $$;

drop policy if exists "avatars: linking" on storage.objects;
create policy "avatars: linking" on storage.objects as restrictive for all
  to authenticated
  using (bucket_id <> 'avatars' or public.link_ok())
  with check (bucket_id <> 'avatars' or public.link_ok());

-- ───────────────────────── API dla aplikacji ─────────────────────────

-- Stan konta po zalogowaniu: czy ma hasło i czy jakaś platforma czeka na potwierdzenie.
create or replace function public.account_status()
returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'has_password', public.account_has_password(auth.uid()),
    'pending_link', case when public.link_ok() then null else (
      select l.provider from public.identity_links l
      where l.user_id = auth.uid() and l.confirmed_at is null
      order by l.created_at desc limit 1
    ) end
  )
$$;
revoke execute on function public.account_status() from public, anon;
grant execute on function public.account_status() to authenticated;

-- Potwierdzenie połączenia hasłem konta. 5 błędnych prób = 15 minut przerwy.
create or replace function public.confirm_identity_link(p_password text)
returns boolean language plpgsql security definer set search_path = '' as $$
declare
  v_fails int;
  v_last timestamptz;
  v_hash text;
begin
  if auth.uid() is null then
    raise exception 'not_authenticated';
  end if;
  if not public.mfa_ok() then
    raise exception 'mfa_required';
  end if;

  select max(failed_attempts), max(last_failed_at) into v_fails, v_last
  from public.identity_links where user_id = auth.uid() and confirmed_at is null;
  if v_fails is null then
    return true;  -- nic nie czeka
  end if;
  if v_fails >= 5 and v_last > now() - interval '15 minutes' then
    raise exception 'too_many_attempts';
  end if;

  select u.encrypted_password into v_hash from auth.users u where u.id = auth.uid();
  if coalesce(v_hash, '') <> '' and extensions.crypt(p_password, v_hash) = v_hash then
    update public.identity_links set confirmed_at = now(), failed_attempts = 0
    where user_id = auth.uid() and confirmed_at is null;
    return true;
  end if;

  update public.identity_links
  set failed_attempts = case when v_fails >= 5 then 1 else failed_attempts + 1 end,
      last_failed_at = now()
  where user_id = auth.uid() and confirmed_at is null;
  return false;
end $$;
revoke execute on function public.confirm_identity_link(text) from public, anon;
grant execute on function public.confirm_identity_link(text) to authenticated;

-- ───────────────────────── Istniejące funkcje ─────────────────────────

-- Przyjęcie zaproszenia omija RLS, więc samo sprawdza 2FA i połączenie kont.
create or replace function public.accept_invite(p_code text)
returns uuid language plpgsql security definer set search_path = public as $$
declare inv home_invites%rowtype;
begin
  if auth.uid() is null then
    raise exception 'not_authenticated';
  end if;
  if not public.mfa_ok() then
    raise exception 'mfa_required';
  end if;
  if not public.link_ok() then
    raise exception 'link_required';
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

-- Nowe konto: nazwa z platformy (Google/Facebook/Microsoft podają imię i nazwisko).
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
declare new_home uuid;
begin
  insert into profiles (id, display_name)
  values (new.id, coalesce(
    nullif(new.raw_user_meta_data ->> 'display_name', ''),
    nullif(new.raw_user_meta_data ->> 'full_name', ''),
    nullif(new.raw_user_meta_data ->> 'name', ''),
    split_part(new.email, '@', 1)
  ));

  insert into homes (name, created_by) values ('Mój dom', new.id) returning id into new_home;
  insert into home_members (home_id, user_id, role) values (new_home, new.id, 'owner');
  return new;
end $$;
