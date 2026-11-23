-- Sviniarski Systems — historia domu: kto, co i kiedy.
--
-- Tabela events (z pierwszej migracji) zbiera trzy rodzaje wpisów:
--  * akcje   — polecenia dla urządzeń i uruchomienia scen (zapisuje Hub),
--  * stany   — zmiany stanów „tak/nie”: włączone/wyłączone, otwarte/zamknięte,
--              wykryto/brak, połączenie (zapisują wyzwalacze poniżej),
--  * zmiany  — zmiany ustawień: pokoje, sceny, nazwy, domownicy, zaproszenia.
-- Temperatur, mocy, pozycji i innych wartości ciągłych tu NIE zapisujemy —
-- od tego są wykresy.
--
-- Wpisy zapisuje wyłącznie baza i Hub. Aplikacja nie ma prawa INSERT na
-- events, więc nikt nie dopisze sobie fałszywej historii.

-- Zapis jednego wpisu. Autor = zalogowany użytkownik (dla zmian z Huba,
-- np. odczytu czujnika, autora brak — to „system”).
create or replace function public.log_event(p_home uuid, p_device uuid, p_kind text, p_payload jsonb)
returns void language plpgsql security definer set search_path = public as $$
begin
  -- Dom jest właśnie usuwany (kaskada) — nie ma już czego opisywać.
  if not exists (select 1 from homes where id = p_home) then
    return;
  end if;
  insert into events (home_id, device_id, kind, payload, actor)
  values (p_home, p_device, p_kind, coalesce(p_payload, '{}'::jsonb), auth.uid());
end $$;
revoke execute on function public.log_event(uuid, uuid, text, jsonb) from public, anon, authenticated;

-- Nazwa osoby do opisu („Anna dołączyła”) — zapamiętana w chwili zdarzenia.
create or replace function public.person_label(p_user uuid)
returns text language sql stable security definer set search_path = public as $$
  select coalesce(nullif(trim(display_name), ''), split_part(email, '@', 1))
  from profiles where id = p_user;
$$;
revoke execute on function public.person_label(uuid) from public, anon, authenticated;

-- ───────────────────────── Urządzenia ─────────────────────────
create or replace function public.devices_history()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  k text;
  old_room text;
  new_room text;
begin
  -- Stany „tak/nie”. Pierwszy odczyt (klucza wcześniej nie było) pomijamy.
  foreach k in array array['on', 'closed', 'detected'] loop
    if old.state ? k and new.state ? k
       and jsonb_typeof(new.state -> k) = 'boolean'
       and old.state -> k is distinct from new.state -> k then
      perform log_event(new.home_id, new.id, 'state_changed',
        jsonb_build_object('key', k, 'value', new.state -> k, 'device', new.name, 'type', new.type));
    end if;
  end loop;

  if old.online is distinct from new.online then
    perform log_event(new.home_id, new.id, 'online_changed',
      jsonb_build_object('value', new.online, 'device', new.name, 'type', new.type));
  end if;

  if old.name is distinct from new.name then
    perform log_event(new.home_id, new.id, 'device_renamed',
      jsonb_build_object('from', old.name, 'to', new.name, 'device', new.name, 'type', new.type));
  end if;

  if old.room_id is distinct from new.room_id then
    select name into old_room from rooms where id = old.room_id;
    select name into new_room from rooms where id = new.room_id;
    -- Usunięcie pokoju samo odpina urządzenia — to opisuje wpis „usunięto pokój”.
    if not (old.room_id is not null and old_room is null and new.room_id is null) then
      perform log_event(new.home_id, new.id, 'device_moved',
        jsonb_build_object('device', new.name, 'type', new.type, 'from', old_room, 'to', new_room));
    end if;
  end if;
  return null;
end $$;

drop trigger if exists devices_history on public.devices;
create trigger devices_history after update on public.devices
  for each row execute function public.devices_history();

-- ───────────────────────── Pokoje ─────────────────────────
create or replace function public.rooms_history()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    perform log_event(new.home_id, null, 'room_created', jsonb_build_object('name', new.name));
  elsif tg_op = 'UPDATE' then
    if old.name is distinct from new.name then
      perform log_event(new.home_id, null, 'room_renamed', jsonb_build_object('from', old.name, 'to', new.name));
    end if;
  else
    perform log_event(old.home_id, null, 'room_deleted', jsonb_build_object('name', old.name));
  end if;
  return null;
end $$;

drop trigger if exists rooms_history on public.rooms;
create trigger rooms_history after insert or update or delete on public.rooms
  for each row execute function public.rooms_history();

-- ───────────────────────── Sceny ─────────────────────────
create or replace function public.scenes_history()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    perform log_event(new.home_id, null, 'scene_created', jsonb_build_object('name', new.name));
  elsif tg_op = 'UPDATE' then
    -- Sama zmiana kolejności na liście to nie zmiana sceny.
    if old.name is distinct from new.name or old.actions is distinct from new.actions then
      perform log_event(new.home_id, null, 'scene_updated', jsonb_build_object('name', new.name, 'from', old.name));
    end if;
  else
    perform log_event(old.home_id, null, 'scene_deleted', jsonb_build_object('name', old.name));
  end if;
  return null;
end $$;

drop trigger if exists scenes_history on public.scenes;
create trigger scenes_history after insert or update or delete on public.scenes
  for each row execute function public.scenes_history();

-- ───────────────────────── Domownicy i zaproszenia ─────────────────────────
create or replace function public.members_history()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    -- Właściciel powstaje razem z domem — to nie jest „dołączenie”.
    if new.role <> 'owner' then
      perform log_event(new.home_id, null, 'member_joined',
        jsonb_build_object('user', new.user_id, 'name', person_label(new.user_id), 'role', new.role));
    end if;
  elsif tg_op = 'UPDATE' then
    if old.role is distinct from new.role then
      perform log_event(new.home_id, null, 'member_role_changed',
        jsonb_build_object('user', new.user_id, 'name', person_label(new.user_id), 'from', old.role, 'to', new.role));
    end if;
  else
    perform log_event(old.home_id, null, 'member_removed',
      jsonb_build_object('user', old.user_id, 'name', person_label(old.user_id), 'role', old.role));
  end if;
  return null;
end $$;

drop trigger if exists members_history on public.home_members;
create trigger members_history after insert or update or delete on public.home_members
  for each row execute function public.members_history();

create or replace function public.invites_history()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  perform log_event(new.home_id, null, 'invite_created', jsonb_build_object('role', new.role));
  return null;
end $$;

drop trigger if exists invites_history on public.home_invites;
create trigger invites_history after insert on public.home_invites
  for each row execute function public.invites_history();

-- ───────────────────────── Dom ─────────────────────────
create or replace function public.homes_history()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if old.name is distinct from new.name then
    perform log_event(new.id, null, 'home_renamed', jsonb_build_object('from', old.name, 'to', new.name));
  end if;
  return null;
end $$;

drop trigger if exists homes_history on public.homes;
create trigger homes_history after update on public.homes
  for each row execute function public.homes_history();

-- Hub co jakiś czas usuwa wpisy starsze niż 30 dni (aplikacja pokazuje 7).
create index if not exists events_created_at_idx on public.events (created_at);
