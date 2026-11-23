# Sviniarski Systems

**innovations for all generations**: jedna aplikacja do całego smart home.
Łączy Supla i eWeLink (później kolejne systemy), działa bez reklam na web, Windows, macOS, iOS i Androidzie.

## Struktura

```
apps/client/        Aplikacja Flutter (web, Windows, macOS, iOS, Android)
services/hub/       Sviniarski Hub: Node.js + TypeScript (integracje, automatyzacje, AI)
supabase/           Migracje bazy danych (konta, domy, urządzenia, RLS)
```

```
[Flutter]  ──Auth/Realtime──▶  [Supabase: konta, domy, urządzenia]
                                        ▲
                                        │ service role
[Hub (Docker, Cloudflare Tunnel)] ──────┘
   ├─ Supla Cloud API (OAuth2)
   ├─ eWeLink API (OAuth2 + WebSocket)
   ├─ silnik automatyzacji między markami
   └─ agent AI
```

Tokeny Supli i eWeLink są szyfrowane w Hubie (AES-256-GCM) i nigdy nie trafiają do aplikacji.
Dzięki temu po zalogowaniu na nowym urządzeniu wszystkie integracje działają od razu.

## Uruchomienie aplikacji

> **Uwaga (Windows):** Flutter jest zainstalowany w `C:\Program Files\flutter`. Spacja w ścieżce psuje
> kompilację natywnych zależności, więc trzeba używać krótkiej ścieżki `C:\PROGRA~1\flutter\bin\flutter.bat`.
> Lepiej przenieść Fluttera do np. `C:\dev\flutter`.
> Budowanie aplikacji Windows wymaga też włączenia **Trybu dewelopera** (`start ms-settings:developers`).

```powershell
cd apps/client
C:\PROGRA~1\flutter\bin\flutter.bat run -d chrome
```

Bez konfiguracji aplikacja startuje w **trybie demo**: logowanie dowolnym e-mailem, dane lokalne.
Z backendem: skopiuj `env.example.json` do `env.json`, uzupełnij i uruchom z `--dart-define-from-file=env.json`.

Testy: `flutter test`, analiza: `flutter analyze`.

## Supabase

1. Załóż darmowy projekt na supabase.com.
2. Wykonaj `supabase/migrations/20261123000000_init.sql` (SQL Editor albo `supabase db push`).
3. URL i klucz *publishable* wpisz do `apps/client/env.json`, a klucz *secret* do `services/hub/.env`.

## Łączenie Supli

Najszybciej przez **token osobisty**: Supla Cloud → Moje konto → Integracje → Tokeny dostępu.
Zaznacz kanały (odczyt i wykonywanie akcji), urządzenia (odczyt) i konto (odczyt), potem wklej token w aplikacji (Integracje → Supla → Połącz).
Logowanie OAuth („Zaloguj przez Supla”) zadziała po zarejestrowaniu aplikacji w Supla Cloud i wpisaniu `SUPLA_CLIENT_ID` i `SUPLA_CLIENT_SECRET` do `.env` Huba.
Redirect URI to `{HUB_PUBLIC_URL}/v1/integrations/supla/callback`.

Supla nie wysyła zmian sama, więc Hub odpytuje ją co `SYNC_INTERVAL_SECONDS` (domyślnie 15 s), a po każdym poleceniu dodatkowo po ~1,5 s.

## Hub

```powershell
cd services/hub
npm install
copy .env.example .env   # uzupełnij
npm run dev              # http://localhost:8787/health
npm test
```

Na własnym sprzęcie (Raspberry Pi, mini-PC) lub darmowym VPS-ie Oracle Always Free:

```bash
docker compose --profile tunnel up -d
```

## Plan

| Faza | Zakres | Stan |
|---|---|---|
| 0 | Monorepo, system kolorów, schemat bazy, szkielet Huba | ✅ |
| 1 | Logowanie, pasek dostępności, motywy, 4 języki, dymek asystenta (lokalny) | ✅ (logowanie demo; Supabase po podpięciu kluczy) |
| 2 | Supla: OAuth, urządzenia, sterowanie, stan na żywo | ✅ kod gotowy, do przetestowania na koncie Supli |
| 3 | eWeLink: OAuth, WebSocket, sterowanie | ⏳ |
| 4 | Pokoje, ulubione, sceny, domownicy i role, dom demonstracyjny | ✅ |
| 5 | Asystent AI (Cloudflare Workers AI, Mistral Small 3.1): sterowanie, sceny, nawigacja, pytania o dom; bez danych osobowych | ✅ (głos – później) |
| 6 | Automatyzacje między markami, harmonogramy, push | ⏳ |
| 7 | Sklepy, instalatory Windows/macOS, hosting web | ⏳ |
