-- Sviniarski Systems — kamery (Imou, później Hikvision) w modelu instalatora.
--
-- Kamery i rejestratory klientów są na koncie instalatora (Sviniarski) u
-- producenta. Administrator platformy przypisuje wybrane kamery do domu
-- klienta (w którym sam jest administratorem); domownicy widzą tylko kamery
-- przypisane do swojego domu. Bramę czy garaż można połączyć z kamerą —
-- po poleceniu na kafelku widać obraz.

alter type public.integration_provider add value if not exists 'imou';
alter type public.integration_provider add value if not exists 'hikvision';

-- Administratorzy platformy (instalatorzy Sviniarski). Wpisuje się ich ręcznie:
--   insert into public.platform_admins (user_id)
--   select id from auth.users where email = 'twoj@adres';
create table if not exists public.platform_admins (
  user_id uuid primary key references auth.users (id) on delete cascade,
  created_at timestamptz not null default now()
);
alter table public.platform_admins enable row level security;
revoke all on public.platform_admins from anon, authenticated;
grant select on public.platform_admins to service_role;

-- Kamera podglądu dla urządzenia (np. brama → kamera na wjazd).
alter table public.devices add column if not exists camera_id uuid references public.devices (id) on delete set null;
grant update (camera_id) on public.devices to authenticated;

-- Kamera musi być z tego samego domu co urządzenie.
create or replace function public.devices_camera_same_home()
returns trigger language plpgsql set search_path = public as $$
begin
  if new.camera_id is not null and not exists (
    select 1 from devices c where c.id = new.camera_id and c.home_id = new.home_id
  ) then
    raise exception 'camera_other_home';
  end if;
  return new;
end $$;

drop trigger if exists devices_camera_same_home on public.devices;
create trigger devices_camera_same_home
  before insert or update of camera_id on public.devices
  for each row execute function public.devices_camera_same_home();
