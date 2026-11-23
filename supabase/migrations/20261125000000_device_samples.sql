-- Sviniarski Systems — historia odczytów urządzeń (wykresy).
-- API Supli nie udostępnia historii liczników energii, więc Hub sam zapisuje
-- próbki co kilka minut. Dotyczy liczników energii, termometrów, czujników
-- wilgotności i innych urządzeń z wartościami liczbowymi.

create table public.device_samples (
  device_id uuid not null references public.devices (id) on delete cascade,
  home_id uuid not null references public.homes (id) on delete cascade,
  ts timestamptz not null default now(),
  -- np. {"power": 1240, "energy": 15234.5, "voltage": [230.1, 231.0, 229.8]}
  values jsonb not null,
  primary key (device_id, ts)
);
create index on public.device_samples (home_id, ts desc);

alter table public.device_samples enable row level security;

create policy "members read samples" on public.device_samples
  for select using (public.is_home_member(home_id));

grant select on public.device_samples to authenticated;
grant all on public.device_samples to service_role;

-- Zagregowana historia dla wykresów: średnia/min/max w przedziałach czasu.
-- security invoker => obowiązuje RLS wywołującego (widzi tylko swoje domy).
create or replace function public.device_history(
  p_device uuid,
  p_from timestamptz,
  p_to timestamptz,
  p_bucket_minutes int default 60
)
returns table (bucket timestamptz, key text, avg double precision, min double precision, max double precision, last double precision)
language sql stable security invoker set search_path = public as $$
  with s as (
    select
      to_timestamp(floor(extract(epoch from ts) / (p_bucket_minutes * 60)) * (p_bucket_minutes * 60)) as bucket,
      ts,
      kv.key,
      (kv.value)::text::double precision as v
    from device_samples, jsonb_each(values) kv
    where device_id = p_device
      and ts >= p_from and ts < p_to
      and jsonb_typeof(kv.value) = 'number'
  )
  select bucket, key, avg(v), min(v), max(v),
         (array_agg(v order by ts desc))[1] as last
  from s
  group by bucket, key
  order by bucket, key;
$$;

grant execute on function public.device_history(uuid, timestamptz, timestamptz, int) to authenticated;
