-- Sviniarski Systems — Hub na Cloudflare Workers.
--
-- Worker ma bardzo mały limit czasu procesora na żądanie, więc ciężką pracę
-- wykonuje baza:
--   * hub_sync_devices    — zapis urządzeń z jednej synchronizacji jednym wywołaniem,
--   * hub_device_charts   — komplet danych do ekranu wykresów (wcześniej serwis FastAPI),
--   * hub_device_forecast — sama prognoza zużycia.
-- Algorytmy są wierne services/analytics/app/analytics.py (tam też są opisy).
-- Funkcje wywołuje tylko Hub (klucz secret); uprawnienia do domu sprawdza Hub.

-- ───────────────────────── Synchronizacja ─────────────────────────

create or replace function public.hub_sync_devices(p_integration uuid, p_devices jsonb)
returns void
language plpgsql
set search_path = public
as $$
declare
  v_home uuid;
  v_provider public.integration_provider;
  v_now timestamptz := now();
begin
  select home_id, provider into v_home, v_provider from integrations where id = p_integration;
  if not found then
    return;
  end if;

  -- Nowe urządzenia dostają nazwę od dostawcy; istniejącym aktualizujemy tylko
  -- typ, możliwości i stan (nazwa i pokój należą do użytkownika).
  insert into devices (home_id, integration_id, provider, external_id, name, type, capabilities, online, state, state_updated_at)
  select v_home, p_integration, v_provider,
         d->>'externalId',
         coalesce(d->>'name', d->>'externalId'),
         d->>'type',
         coalesce(array(select jsonb_array_elements_text(coalesce(d->'capabilities', '[]'::jsonb))), '{}'),
         coalesce((d->>'online')::boolean, false),
         coalesce(d->'state', '{}'::jsonb),
         v_now
  from jsonb_array_elements(p_devices) d
  on conflict (integration_id, external_id) do update
    set type = excluded.type,
        capabilities = excluded.capabilities,
        online = excluded.online,
        state = excluded.state,
        state_updated_at = excluded.state_updated_at;

  -- Urządzenia, które zniknęły u dostawcy, są offline.
  update devices set online = false
  where integration_id = p_integration
    and online
    and external_id not in (select d->>'externalId' from jsonb_array_elements(p_devices) d);

  update integrations set status = 'connected', last_error = null, last_sync_at = v_now
  where id = p_integration;
end;
$$;

-- ───────────────────────── Analityka: pomocnicze ─────────────────────────

-- Zaokrąglenie do 3 miejsc (jak _f w Pythonie); null zostaje null.
create or replace function public.hub_r(x double precision)
returns double precision language sql immutable as $$
  select case when x is null or x = 'NaN'::float8 then null else round(x::numeric, 3)::float8 end
$$;

-- Czas w formacie ISO 8601 (UTC).
create or replace function public.hub_iso(t timestamptz)
returns text language sql immutable as $$
  select to_char(t at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"')
$$;

-- „Ile czasu temu” w czasie lokalnym (jak w Pythonie: 30 dni wstecz to ta sama
-- godzina zegarowa, także po zmianie czasu letniego/zimowego).
create or replace function public.hub_ago(p_now timestamptz, p_span interval, p_tz text)
returns timestamptz language sql immutable as $$
  select ((p_now at time zone p_tz) - p_span) at time zone p_tz
$$;

-- Wartości liczbowe jednego klucza w przedziale [p_from, p_to).
create or replace function public.hub_values(p_device uuid, p_key text, p_from timestamptz, p_to timestamptz)
returns table (ts timestamptz, v double precision)
language sql stable set search_path = public as $$
  select s.ts, (s.values->>p_key)::double precision
  from device_samples s
  where s.device_id = p_device and s.ts >= p_from and s.ts < p_to
    and jsonb_typeof(s.values->p_key) = 'number'
  order by s.ts
$$;

-- Przyrosty licznika narastającego: spadki (wyzerowanie) i nierealne skoki
-- (powyżej max(5, 20 × mediana dodatnich przyrostów)) liczone jako 0.
create or replace function public.hub_increments(p_device uuid, p_key text, p_from timestamptz, p_to timestamptz)
returns table (ts timestamptz, inc double precision)
language sql stable set search_path = public as $$
  with s as (
    select x.ts, x.v - lag(x.v) over (order by x.ts) as d
    from hub_values(p_device, p_key, p_from, p_to) x
  ),
  c as (
    select greatest(5, 20 * coalesce(percentile_cont(0.5) within group (order by d) filter (where d > 0), 0)) as cap
    from s
  )
  select s.ts, case when s.d is null or s.d <= 0 or s.d > c.cap then 0 else s.d end
  from s, c
  order by s.ts
$$;

create or replace function public.hub_used(p_device uuid, p_key text, p_from timestamptz, p_to timestamptz)
returns double precision
language sql stable set search_path = public as $$
  select coalesce(sum(inc), 0) from hub_increments(p_device, p_key, p_from, p_to)
$$;

-- Czy w przedziale jest jakakolwiek liczbowa wartość klucza.
create or replace function public.hub_has(p_device uuid, p_key text, p_from timestamptz, p_to timestamptz)
returns boolean
language sql stable set search_path = public as $$
  select exists (select 1 from hub_values(p_device, p_key, p_from, p_to))
$$;

-- Serie w przedziałach (origin = początek zakresu): avg/min/max/last dla każdego klucza.
create or replace function public.hub_series(p_device uuid, p_keys text[], p_from timestamptz, p_to timestamptz, p_bucket_minutes int)
returns jsonb
language sql stable set search_path = public as $$
  with x as (
    select k.key, date_bin(make_interval(mins => p_bucket_minutes), s.ts, p_from) as b, s.ts,
           (s.values->>k.key)::double precision as v
    from device_samples s
    cross join unnest(p_keys) as k(key)
    where s.device_id = p_device and s.ts >= p_from and s.ts < p_to
      and jsonb_typeof(s.values->k.key) = 'number'
  ),
  g as (
    select key, b, avg(v) as a, min(v) as mn, max(v) as mx, (array_agg(v order by ts desc))[1] as l
    from x group by key, b
  ),
  per_key as (
    select key, jsonb_agg(jsonb_build_object(
      't', hub_iso(b), 'avg', hub_r(a), 'min', hub_r(mn), 'max', hub_r(mx), 'last', hub_r(l)
    ) order by b) as pts
    from g group by key
  )
  select coalesce(jsonb_object_agg(key, pts), '{}'::jsonb) from per_key
$$;

create or replace function public.hub_stats(p_device uuid, p_keys text[], p_from timestamptz, p_to timestamptz)
returns jsonb
language sql stable set search_path = public as $$
  with x as (
    select k.key, s.ts, (s.values->>k.key)::double precision as v
    from device_samples s
    cross join unnest(p_keys) as k(key)
    where s.device_id = p_device and s.ts >= p_from and s.ts < p_to
      and jsonb_typeof(s.values->k.key) = 'number'
  )
  select coalesce(jsonb_object_agg(key, st), '{}'::jsonb) from (
    select key, jsonb_build_object(
      'avg', hub_r(avg(v)), 'min', hub_r(min(v)), 'max', hub_r(max(v)),
      'last', hub_r((array_agg(v order by ts desc))[1])
    ) as st
    from x group by key
  ) q
$$;

-- Zużycie na dzień (czas lokalny) + koszt; dzisiejszy dzień jest częściowy.
create or replace function public.hub_daily_usage(
  p_device uuid, p_key text, p_from timestamptz, p_to timestamptz,
  p_days int, p_now timestamptz, p_price double precision, p_tz text
)
returns jsonb
language sql stable set search_path = public as $$
  with d as (
    select (ts at time zone p_tz)::date as day, sum(inc) as v
    from hub_increments(p_device, p_key, p_from, p_to)
    group by 1
  )
  select coalesce(jsonb_agg(jsonb_build_object(
    'date', to_char(day, 'YYYY-MM-DD'),
    'value', hub_r(v),
    'cost', case when p_price is null then null else hub_r(v * p_price) end,
    'partial', day = (p_now at time zone p_tz)::date
  ) order by day), '[]'::jsonb)
  from d
  where day >= (p_now at time zone p_tz)::date - (p_days - 1)
    -- Do dwóch wartości potrzeba przynajmniej dwóch próbek w całym zakresie.
    and (select count(*) from hub_values(p_device, p_key, p_from, p_to)) >= 2
$$;

-- Dzienne min / średnia / max (np. temperatura).
create or replace function public.hub_daily_range(
  p_device uuid, p_key text, p_from timestamptz, p_to timestamptz, p_days int, p_now timestamptz, p_tz text
)
returns jsonb
language sql stable set search_path = public as $$
  with d as (
    select (ts at time zone p_tz)::date as day, min(v) as mn, avg(v) as a, max(v) as mx
    from hub_values(p_device, p_key, p_from, p_to)
    where (ts at time zone p_tz)::date >= (p_now at time zone p_tz)::date - (p_days - 1)
    group by 1
  )
  select coalesce(jsonb_agg(jsonb_build_object(
    'date', to_char(day, 'YYYY-MM-DD'), 'min', hub_r(mn), 'avg', hub_r(a), 'max', hub_r(mx)
  ) order by day), '[]'::jsonb)
  from d
$$;

-- Średnia moc w każdej godzinie doby: dni robocze / weekend (null = brak danych).
create or replace function public.hub_hourly_profile(p_device uuid, p_from timestamptz, p_to timestamptz, p_tz text)
returns jsonb
language sql stable set search_path = public as $$
  with x as (
    select extract(hour from ts at time zone p_tz)::int as hr,
           extract(isodow from ts at time zone p_tz) >= 6 as weekend,
           v
    from hub_values(p_device, 'power', p_from, p_to)
  ),
  g as (select weekend, hr, avg(v) as a from x group by 1, 2)
  select case when not exists (select 1 from x) then null else jsonb_build_object(
    'weekday', (select jsonb_agg(hub_r(g.a) order by h) from generate_series(0, 23) h left join g on g.hr = h and not g.weekend),
    'weekend', (select jsonb_agg(hub_r(g.a) order by h) from generate_series(0, 23) h left join g on g.hr = h and g.weekend)
  ) end
$$;

-- ───────────────────────── Prognoza ─────────────────────────

-- Prognoza zużycia na dziś i na cały miesiąc: profil godzina × typ dnia z 28 dni.
-- p_from / p_to: zakres pobranej historii (jak df w Pythonie).
create or replace function public.hub_forecast(
  p_device uuid, p_from timestamptz, p_to timestamptz, p_now timestamptz, p_price double precision, p_tz text
)
returns jsonb
language plpgsql stable set search_path = public as $$
declare
  v_hist_from timestamptz := hub_ago(p_now, interval '28 days', p_tz);
  v_profile jsonb;
  v_fallback double precision;
  v_local timestamp := p_now at time zone p_tz;
  v_midnight timestamptz := date_trunc('day', v_local) at time zone p_tz;
  v_tomorrow timestamptz := (date_trunc('day', v_local) + interval '1 day') at time zone p_tz;
  v_month_start timestamptz := date_trunc('month', v_local) at time zone p_tz;
  v_next_month timestamptz := (date_trunc('month', v_local) + interval '1 month') at time zone p_tz;
  v_today_so_far double precision;
  v_month_so_far double precision;
  v_today_rest double precision;
  v_month_rest double precision;
  v_min timestamptz;
  v_max timestamptz;
  v_n bigint;
  v_days double precision;
begin
  if not hub_has(p_device, 'power', p_from, p_to) or not hub_has(p_device, 'energy', p_from, p_to) then
    return null;
  end if;
  v_profile := hub_hourly_profile(p_device, greatest(p_from, v_hist_from), p_to, p_tz);
  if v_profile is null then
    return null;
  end if;
  select avg(v) into v_fallback from hub_values(p_device, 'power', greatest(p_from, v_hist_from), p_to);

  v_today_so_far := hub_used(p_device, 'energy', greatest(p_from, v_midnight), p_to);
  v_month_so_far := hub_used(p_device, 'energy', greatest(p_from, v_month_start), p_to);

  -- Reszta okresu: godzina po godzinie, moc z profilu (brak → drugi typ dnia → średnia).
  select
    coalesce(sum(kwh) filter (where seg_end <= v_tomorrow), 0),
    coalesce(sum(kwh), 0)
  into v_today_rest, v_month_rest
  from (
    select seg_end,
           coalesce(
             (v_profile -> (case when we then 'weekend' else 'weekday' end) ->> hr)::float8,
             (v_profile -> (case when we then 'weekday' else 'weekend' end) ->> hr)::float8,
             v_fallback
           ) * extract(epoch from seg_end - seg_start) / 3600 / 1000 as kwh
    from (
      select greatest(h, p_now) as seg_start,
             least(h + interval '1 hour', v_next_month) as seg_end,
             extract(hour from greatest(h, p_now) at time zone p_tz)::int as hr,
             extract(isodow from greatest(h, p_now) at time zone p_tz) >= 6 as we
      from generate_series(date_trunc('hour', p_now), v_next_month - interval '1 microsecond', interval '1 hour') h
    ) segs
    where seg_end > seg_start
  ) q;
  -- „Dziś” kończy się o północy, a godziny w ramach jednej doby nie przekraczają północy,
  -- więc filtr seg_end <= jutro wybiera dokładnie resztę dnia (gdy miesiąc kończy się dziś — też).

  select min(ts), max(ts), count(*) into v_min, v_max, v_n
  from device_samples where device_id = p_device and ts >= p_from and ts < p_to;
  v_days := case when v_n > 1 then extract(epoch from v_max - v_min) / 86400 else 0 end;

  return jsonb_build_object(
    'today', jsonb_build_object(
      'so_far', hub_r(v_today_so_far),
      'forecast', hub_r(v_today_so_far + v_today_rest),
      'cost', case when p_price is null then null else hub_r((v_today_so_far + v_today_rest) * p_price) end
    ),
    'month', jsonb_build_object(
      'so_far', hub_r(v_month_so_far),
      'forecast', hub_r(v_month_so_far + v_month_rest),
      'cost', case when p_price is null then null else hub_r((v_month_so_far + v_month_rest) * p_price) end,
      'partial_history', not (v_min <= v_month_start + interval '1 hour')
    ),
    'history_days', hub_r(v_days),
    'confidence', case when v_days >= 21 then 'high' when v_days >= 7 then 'medium' else 'low' end,
    'method', 'hour-of-week profile (28 days)'
  );
end;
$$;

-- ───────────────────────── Anomalie ─────────────────────────

-- Nietypowo wysokie zużycie: punkt wyraźnie powyżej mediany dla tej godziny doby
-- (próg: max(3 × 1,4826 × MAD, 60% mediany, 150 W)); punkty co ≤ 20 min łączymy w epizody.
create or replace function public.hub_anomalies(
  p_device uuid, p_from timestamptz, p_to timestamptz, p_start timestamptz, p_tz text
)
returns jsonb
language sql stable set search_path = public as $$
  with s as (
    select ts, v, extract(hour from ts at time zone p_tz)::int as hr
    from hub_values(p_device, 'power', p_from, p_to)
  ),
  med as (select hr, percentile_cont(0.5) within group (order by v) as m from s group by hr),
  mad as (
    select s.hr, percentile_cont(0.5) within group (order by abs(s.v - med.m)) as d
    from s join med using (hr) group by s.hr
  ),
  flagged as (
    select s.ts, s.v, med.m
    from s join med using (hr) join mad using (hr)
    where s.ts >= p_start
      and s.v - med.m > greatest(3 * 1.4826 * mad.d, 0.6 * med.m, 150)
  ),
  marked as (
    select *, case when ts - lag(ts) over (order by ts) <= interval '20 minutes' then 0 else 1 end as new_group
    from flagged
  ),
  grouped as (select *, sum(new_group) over (order by ts) as gid from marked),
  episodes as (
    select min(ts) as st, max(ts) as en, max(v) as peak, (array_agg(m order by ts))[1] as expected
    from grouped group by gid
  ),
  last20 as (select * from episodes order by st desc limit 20)
  select case
    when (select max(ts) - min(ts) from s) is null
      or (select max(ts) - min(ts) from s) < interval '3 days' then '[]'::jsonb
    else coalesce((select jsonb_agg(jsonb_build_object(
      'start', hub_iso(st), 'end', hub_iso(en), 'peak', hub_r(peak), 'expected', hub_r(expected), 'kind', 'high'
    ) order by st) from last20), '[]'::jsonb)
  end
$$;

-- ───────────────────────── Wykresy: komplet dla ekranu ─────────────────────────

create or replace function public.hub_device_charts(
  p_device uuid,
  p_range text default '24h',
  p_now timestamptz default now(),
  p_tz text default 'Europe/Warsaw'
)
returns jsonb
language plpgsql stable set search_path = public as $$
declare
  d record;
  v_span interval;
  v_bucket int;
  v_start timestamptz;
  v_from timestamptz;  -- początek pobranej historii (df)
  v_to timestamptz := p_now + interval '1 minute';
  v_keys text[];
  v_price double precision;
  v_days int;
  v_out jsonb;
  v_key text;
begin
  select id, type, name, state into d from devices where id = p_device;
  if not found then
    return null;
  end if;

  if p_range not in ('24h', '7d', '30d') then
    p_range := '24h';
  end if;
  v_span := case p_range when '7d' then interval '7 days' when '30d' then interval '30 days' else interval '24 hours' end;
  v_bucket := case p_range when '7d' then 120 when '30d' then 360 else 15 end;
  v_start := hub_ago(p_now, v_span, p_tz);
  v_days := case p_range when '30d' then 30 else 7 end;
  v_keys := case d.type
    when 'energy_meter' then array['power', 'energy']
    when 'counter' then array['value']
    when 'thermometer' then array['temperature', 'humidity']
    when 'humidity' then array['humidity']
    else array['value']
  end;
  -- Ile historii: zakres wykresu + dni do zużycia dziennego / prognozy.
  v_from := hub_ago(p_now, case
    when d.type = 'energy_meter' then greatest(v_span, interval '31 days') + interval '1 day'
    else greatest(v_span, case when p_range = '30d' then interval '30 days' else interval '7 days' end) + interval '1 day'
  end, p_tz);
  v_price := case when jsonb_typeof(d.state->'pricePerUnit') = 'number' then (d.state->>'pricePerUnit')::float8 end;

  v_out := jsonb_build_object(
    'device', jsonb_build_object('id', d.id, 'type', d.type, 'name', d.name),
    'range', p_range,
    'bucket_minutes', v_bucket,
    'from', hub_iso(v_start),
    'to', hub_iso(p_now),
    'series', hub_series(p_device, v_keys, v_start, p_now, v_bucket),
    'stats', hub_stats(p_device, v_keys, v_start, p_now),
    'currency', d.state->'currency'
  );

  if d.type = 'energy_meter' then
    v_out := v_out || jsonb_build_object(
      'used', case when hub_has(p_device, 'energy', v_from, v_to) then hub_r(hub_used(p_device, 'energy', v_start, p_now)) end,
      'phases', hub_series(p_device, array['power1','power2','power3','voltage1','voltage2','voltage3','current1','current2','current3'], v_start, p_now, v_bucket),
      'daily', hub_daily_usage(p_device, 'energy', v_from, v_to, v_days, p_now, v_price, p_tz),
      'profile', hub_hourly_profile(p_device, greatest(v_from, hub_ago(p_now, interval '28 days', p_tz)), v_to, p_tz),
      'forecast', hub_forecast(p_device, v_from, v_to, p_now, v_price, p_tz),
      'anomalies', hub_anomalies(p_device, v_from, v_to, v_start, p_tz)
    );
  elsif d.type = 'counter' then
    v_out := v_out || jsonb_build_object(
      'used', case when hub_has(p_device, 'value', v_from, v_to) then hub_r(hub_used(p_device, 'value', v_start, p_now)) end,
      'daily', hub_daily_usage(p_device, 'value', v_from, v_to, v_days, p_now, v_price, p_tz)
    );
  elsif d.type in ('thermometer', 'humidity') then
    v_key := case when hub_has(p_device, 'temperature', v_from, v_to) then 'temperature' else 'humidity' end;
    v_out := v_out || jsonb_build_object('daily_range', hub_daily_range(p_device, v_key, v_from, v_to, v_days, p_now, p_tz));
  end if;
  return v_out;
end;
$$;

create or replace function public.hub_device_forecast(
  p_device uuid,
  p_now timestamptz default now(),
  p_tz text default 'Europe/Warsaw'
)
returns jsonb
language sql stable set search_path = public as $$
  select jsonb_build_object(
    'forecast', hub_forecast(
      d.id, hub_ago(p_now, interval '32 days', p_tz), p_now + interval '1 minute', p_now,
      case when jsonb_typeof(d.state->'pricePerUnit') = 'number' then (d.state->>'pricePerUnit')::float8 end,
      p_tz
    ),
    'currency', d.state->'currency'
  )
  from devices d where d.id = p_device
$$;

-- ───────────────────────── Uprawnienia: tylko Hub ─────────────────────────

do $$
declare f text;
begin
  foreach f in array array[
    'hub_sync_devices(uuid, jsonb)',
    'hub_r(double precision)',
    'hub_iso(timestamptz)',
    'hub_ago(timestamptz, interval, text)',
    'hub_values(uuid, text, timestamptz, timestamptz)',
    'hub_increments(uuid, text, timestamptz, timestamptz)',
    'hub_used(uuid, text, timestamptz, timestamptz)',
    'hub_has(uuid, text, timestamptz, timestamptz)',
    'hub_series(uuid, text[], timestamptz, timestamptz, int)',
    'hub_stats(uuid, text[], timestamptz, timestamptz)',
    'hub_daily_usage(uuid, text, timestamptz, timestamptz, int, timestamptz, double precision, text)',
    'hub_daily_range(uuid, text, timestamptz, timestamptz, int, timestamptz, text)',
    'hub_hourly_profile(uuid, timestamptz, timestamptz, text)',
    'hub_forecast(uuid, timestamptz, timestamptz, timestamptz, double precision, text)',
    'hub_anomalies(uuid, timestamptz, timestamptz, timestamptz, text)',
    'hub_device_charts(uuid, text, timestamptz, text)',
    'hub_device_forecast(uuid, timestamptz, text)'
  ] loop
    execute format('revoke all on function public.%s from public, anon, authenticated', f);
    execute format('grant execute on function public.%s to service_role', f);
  end loop;
end;
$$;
