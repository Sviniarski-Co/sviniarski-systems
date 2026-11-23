-- Sviniarski Systems — profil użytkownika: zdjęcie, nick, ustawienia przypisane do konta.

-- ───────────────────────── Profil ─────────────────────────
alter table public.profiles add column if not exists avatar_url text;
-- Wygląd i dostępność (motyw, rozmiar tekstu, język, wybrany dom…) —
-- należą do konta, więc są takie same na każdym urządzeniu użytkownika.
alter table public.profiles add column if not exists preferences jsonb not null default '{}'::jsonb;

-- Nick: najwyżej 40 znaków (aplikacja wymaga też minimum 2 przy edycji;
-- nazwa domyślna z e-maila może być krótsza, np. „a” z a@x.pl).
update public.profiles set display_name = left(trim(display_name), 40)
  where display_name is not null and char_length(trim(display_name)) > 40;
alter table public.profiles drop constraint if exists profiles_display_name_len;
alter table public.profiles add constraint profiles_display_name_len
  check (display_name is null or char_length(trim(display_name)) between 1 and 40);

-- Nowe konta: nazwa domyślna z e-maila przycięta do 40 znaków.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
declare new_home uuid;
begin
  insert into profiles (id, display_name, email, locale)
  values (
    new.id,
    left(coalesce(nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''), split_part(new.email, '@', 1)), 40),
    new.email,
    coalesce(new.raw_user_meta_data ->> 'locale', 'pl')
  );

  insert into homes (name, created_by) values ('Mój dom', new.id) returning id into new_home;
  insert into home_members (home_id, user_id, role) values (new_home, new.id, 'owner');
  return new;
end $$;

-- E-mail w profilu widzą domownicy, więc użytkownik NIE może go wpisać sam —
-- synchronizuje go wyzwalacz z auth.users po potwierdzonej zmianie adresu.
revoke update on public.profiles from authenticated;
grant update (display_name, avatar_url, preferences, locale) on public.profiles to authenticated;

create or replace function public.sync_profile_email()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.email is distinct from old.email then
    update profiles set email = new.email where id = new.id;
  end if;
  return new;
end $$;

drop trigger if exists on_auth_user_email_changed on auth.users;
create trigger on_auth_user_email_changed
  after update of email on auth.users
  for each row execute function public.sync_profile_email();

-- ───────────────────────── Zdjęcia profilowe (Storage) ─────────────────────────
-- Publiczny odczyt (zdjęcie widać w aplikacji i u domowników), zapis tylko do
-- własnego folderu: avatars/<id użytkownika>/…  Limit 2 MB, tylko obrazy.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatars', 'avatars', true, 2097152, array['image/png', 'image/jpeg', 'image/webp'])
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "avatars: read" on storage.objects;
drop policy if exists "avatars: upload own" on storage.objects;
drop policy if exists "avatars: update own" on storage.objects;
drop policy if exists "avatars: delete own" on storage.objects;

-- Odczyt wierszy jest potrzebny przy wgrywaniu (INSERT … RETURNING) i nadpisywaniu.
create policy "avatars: read" on storage.objects
  for select to authenticated
  using (bucket_id = 'avatars');

create policy "avatars: upload own" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "avatars: update own" on storage.objects
  for update to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text)
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "avatars: delete own" on storage.objects
  for delete to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

-- Realtime: zmiana nicku/zdjęcia od razu na wszystkich urządzeniach.
alter publication supabase_realtime add table public.profiles;
