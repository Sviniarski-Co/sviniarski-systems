-- Sviniarski Systems — automatyzacje „jeśli → to” i usuwanie konta.

-- ═════════════════════════ Automatyzacje ═════════════════════════
--
-- Tabela public.automations istnieje od pierwszej migracji (RLS: członkowie
-- czytają, administratorzy zarządzają). Format:
--   trigger    {"type":"schedule","at":"22:00","days":[1,2,3,4,5],"tz":"Europe/Warsaw"}
--              {"type":"device","device_id":"…","key":"on","op":"eq|gt|lt","value":true}
--   conditions [{"type":"time_between","from":"08:00","to":"22:00","tz":"Europe/Warsaw"},
--               {"type":"device","device_id":"…","key":"closed","op":"eq","value":true}]
--   actions    [{"type":"device","device_id":"…","command":{…}}, {"type":"scene","scene_id":"…"}]
--
-- Wyzwalacz „urządzenie” wykrywa baza (trigger na devices) w chwili zmiany
-- stanu; harmonogram sprawdza Hub co kilkanaście sekund. Oba trafiają do
-- kolejki, którą Hub odbiera (hub_claim_automations) i wykonuje.

alter table public.automations add column if not exists sort_order int not null default 0;
create index if not exists automations_home on public.automations (home_id);
create index if not exists automations_device_trigger
  on public.automations ((trigger ->> 'device_id')) where enabled and trigger ->> 'type' = 'device';

-- Nowe automatyzacje widać na żywo na wszystkich urządzeniach.
do $$ begin
  alter publication supabase_realtime add table public.automations;
exception when duplicate_object then null;
end $$;

create table if not exists public.automation_queue (
  id bigint generated always as identity primary key,
  automation_id uuid not null references public.automations (id) on delete cascade,
  home_id uuid not null references public.homes (id) on delete cascade,
  reason text not null,
  created_at timestamptz not null default now()
);
alter table public.automation_queue enable row level security;
revoke all on public.automation_queue from anon, authenticated;
grant all on public.automation_queue to service_role;
grant select, update on public.automations to service_role;

-- Czy stan urządzenia spełnia warunek (klucz, operator, wartość).
create or replace function public.automation_state_matches(p_state jsonb, p_key text, p_op text, p_value jsonb)
returns boolean language sql immutable as $$
  select case p_op
    when 'eq' then coalesce(p_state -> p_key = p_value, false)
    when 'gt' then jsonb_typeof(p_state -> p_key) = 'number' and jsonb_typeof(p_value) = 'number'
                   and (p_state ->> p_key)::float8 > (p_value #>> '{}')::float8
    when 'lt' then jsonb_typeof(p_state -> p_key) = 'number' and jsonb_typeof(p_value) = 'number'
                   and (p_state ->> p_key)::float8 < (p_value #>> '{}')::float8
    else false
  end
$$;

-- Zmiana stanu urządzenia: automatyzacje, których warunek właśnie zaczął być
-- spełniony (przejście, nie każdy odczyt), trafiają do kolejki.
create or replace function public.automation_device_changed()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.state is not distinct from old.state then
    return new;
  end if;
  insert into automation_queue (automation_id, home_id, reason)
  select a.id, a.home_id, 'device'
  from automations a
  where a.enabled
    and a.home_id = new.home_id
    and a.trigger ->> 'type' = 'device'
    and a.trigger ->> 'device_id' = new.id::text
    and automation_state_matches(new.state, a.trigger ->> 'key', a.trigger ->> 'op', a.trigger -> 'value')
    and not automation_state_matches(old.state, a.trigger ->> 'key', a.trigger ->> 'op', a.trigger -> 'value')
    and not exists (select 1 from automation_queue q where q.automation_id = a.id);
  return new;
end $$;

drop trigger if exists on_device_state_automation on public.devices;
create trigger on_device_state_automation
  after update of state on public.devices
  for each row execute function public.automation_device_changed();

-- Hub (co kilkanaście sekund): dokłada harmonogramy, których pora właśnie
-- nadeszła, i odbiera kolejkę. Zwraca automatyzacje do wykonania.
create or replace function public.hub_claim_automations(p_now timestamptz default now(), p_limit int default 10)
returns jsonb language plpgsql set search_path = public as $$
declare v_out jsonb;
begin
  insert into automation_queue (automation_id, home_id, reason)
  select a.id, a.home_id, 'schedule'
  from automations a
  cross join lateral (select coalesce(nullif(a.trigger ->> 'tz', ''), 'Europe/Warsaw') as tz) z
  where a.enabled
    and a.trigger ->> 'type' = 'schedule'
    and to_char(p_now at time zone z.tz, 'HH24:MI') = a.trigger ->> 'at'
    and (
      jsonb_typeof(a.trigger -> 'days') is distinct from 'array'
      or jsonb_array_length(a.trigger -> 'days') = 0
      or a.trigger -> 'days' @> to_jsonb(extract(isodow from p_now at time zone z.tz)::int)
    )
    and (a.last_run_at is null or a.last_run_at < p_now - interval '90 seconds')
    and not exists (select 1 from automation_queue q where q.automation_id = a.id);

  with claimed as (
    delete from automation_queue q
    where q.id in (select id from automation_queue order by id limit p_limit)
    returning q.automation_id, q.reason
  ),
  touched as (
    update automations a set last_run_at = p_now
    from claimed c where a.id = c.automation_id and a.enabled
    returning a.id, a.home_id, a.name, a.conditions, a.actions, c.reason
  )
  select coalesce(jsonb_agg(to_jsonb(t)), '[]'::jsonb) into v_out from touched t;
  return v_out;
end $$;

revoke execute on function public.automation_state_matches(jsonb, text, text, jsonb) from public, anon;
revoke execute on function public.hub_claim_automations(timestamptz, int) from public, anon, authenticated;
grant execute on function public.hub_claim_automations(timestamptz, int) to service_role;

-- ═════════════════════════ Akceptacja regulaminu ═════════════════════════

-- Wersja (data) regulaminu, którą użytkownik zaakceptował. Po zmianie
-- regulaminu aplikacja raz prosi o ponowną akceptację.
alter table public.profiles add column if not exists terms_accepted text;
grant update (terms_accepted) on public.profiles to authenticated;

-- ═════════════════════════ Usuwanie konta ═════════════════════════

-- Hub sprawdza, czy konto ma hasło (wtedy usunięcie wymaga hasła).
grant execute on function public.account_has_password(uuid) to service_role;

-- Sprząta dane użytkownika przed usunięciem konta w Supabase Auth.
--  * dom, w którym jest jedynym członkiem — usuwany razem z urządzeniami,
--    scenami, integracjami i historią,
--  * dom z innymi członkami — właścicielem zostaje administrator (albo
--    najdłużej obecny członek), a dom zostaje,
--  * w historii i w domach zostaje wpis bez wskazania osoby (null).
create or replace function public.hub_delete_account_data(p_user uuid)
returns void language plpgsql security definer set search_path = public as $$
declare h record; v_next uuid;
begin
  for h in select m.home_id from home_members m where m.user_id = p_user and m.role = 'owner' loop
    select m.user_id into v_next from home_members m
    where m.home_id = h.home_id and m.user_id <> p_user
    order by (m.role = 'admin') desc, m.created_at
    limit 1;
    if v_next is null then
      delete from homes where id = h.home_id;
    else
      update home_members set role = 'owner' where home_id = h.home_id and user_id = v_next;
      update homes set created_by = v_next where id = h.home_id;
    end if;
  end loop;

  update homes set created_by = (
    select m.user_id from home_members m where m.home_id = homes.id and m.role = 'owner' and m.user_id <> p_user limit 1
  ) where created_by = p_user
    and exists (select 1 from home_members m where m.home_id = homes.id and m.role = 'owner' and m.user_id <> p_user);

  delete from home_members where user_id = p_user;
  update events set actor = null where actor = p_user;
  update automations set created_by = null where created_by = p_user;
  update integrations set connected_by = null where connected_by = p_user;
  update home_invites set created_by = null where created_by = p_user;
  update home_invites set accepted_by = null where accepted_by = p_user;
end $$;

revoke execute on function public.hub_delete_account_data(uuid) from public, anon, authenticated;
grant execute on function public.hub_delete_account_data(uuid) to service_role;
