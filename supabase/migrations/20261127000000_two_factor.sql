-- Sviniarski Systems — logowanie dwuetapowe (TOTP) pilnowane przez bazę.
--
-- Konto z włączonym 2FA po samym haśle (albo Google) dostaje sesję „aal1”.
-- Dopiero kod z aplikacji uwierzytelniającej podnosi ją do „aal2”.
-- Aplikacja pokazuje wtedy ekran kodu, ale to baza jest ostatnią linią obrony:
-- ktoś, kto zna tylko hasło, nie odczyta ani nie zmieni żadnych danych,
-- nawet wysyłając zapytania bezpośrednio do API.

-- Czy bieżąca sesja spełnia wymagania 2FA tego konta:
--  * konto bez 2FA — każda sesja,
--  * konto z 2FA   — tylko sesja potwierdzona kodem (aal2).
create or replace function public.mfa_ok()
returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce(auth.jwt() ->> 'aal', 'aal1') = 'aal2'
      or not exists (
        select 1 from auth.mfa_factors f
        where f.user_id = auth.uid() and f.status = 'verified'
      );
$$;
revoke execute on function public.mfa_ok() from public, anon;
grant execute on function public.mfa_ok() to authenticated;

-- Polityka RESTRYKCYJNA na każdej tabeli: działa razem (AND) z dotychczasowymi
-- politykami, więc niczego nie poszerza — tylko dokłada warunek 2FA.
-- Pętla obejmuje też tabele dodane w przyszłych migracjach, jeśli ten plik
-- zostanie uruchomiony ponownie.
do $$
declare t text;
begin
  for t in select tablename from pg_tables where schemaname = 'public' loop
    execute format('drop policy if exists "mfa: aal2 when enrolled" on public.%I', t);
    execute format(
      'create policy "mfa: aal2 when enrolled" on public.%I as restrictive for all '
      'to authenticated using (public.mfa_ok()) with check (public.mfa_ok())', t);
  end loop;
end $$;

-- Zdjęcia profilowe: wgrywanie, podmiana i usuwanie też wymagają 2FA.
-- (Publiczny odczyt przez adres URL nie przechodzi przez te polityki.)
drop policy if exists "avatars: mfa" on storage.objects;
create policy "avatars: mfa" on storage.objects as restrictive for all
  to authenticated
  using (bucket_id <> 'avatars' or public.mfa_ok())
  with check (bucket_id <> 'avatars' or public.mfa_ok());

-- Przyjęcie zaproszenia działa z uprawnieniami właściciela funkcji (omija RLS),
-- więc sprawdza 2FA samodzielnie.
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
