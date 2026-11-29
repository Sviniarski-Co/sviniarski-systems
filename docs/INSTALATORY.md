# Instalatory aplikacji i aktualizacje

Workflow `.github/workflows/apps.yml` („Apps”) po każdym pushu na `main`,
który zmienia `apps/client/**`, buduje:

| Platforma | Plik | Kiedy |
|---|---|---|
| Windows | `SviniarskiSystems-Windows-Setup.exe` (Inno Setup, bez admina) | każdy push |
| Android | `SviniarskiSystems-Android.apk` | każdy push |
| macOS | `SviniarskiSystems-macOS.zip` (niepodpisany) | tylko ręcznie: Actions → Apps → Run workflow → „macOS” |
| iOS | — | wymaga konta Apple Developer (App Store / TestFlight) |
| Web | systems.sviniarskico.com | workflow „Deploy”, jak dotąd |

Każdy przebieg tworzy GitHub Release `app-v<wersja>-<build>` (archiwum —
repo jest prywatne, więc te pliki nie są publiczne) i, gdy skonfigurowane
jest R2, wysyła pliki do Cloudflare R2:

```
<DOWNLOADS_URL>/apps/latest.json                       ← lista najnowszych wersji
<DOWNLOADS_URL>/apps/latest/SviniarskiSystems-…        ← zawsze najnowszy plik (link na stronę)
<DOWNLOADS_URL>/apps/<build>/SviniarskiSystems-…       ← konkretna wersja (nie zmienia się)
```

## Powiadomienie o aktualizacji

Aplikacja (Windows, Android, macOS) przy starcie i co 6 godzin pobiera
`latest.json`. Jeśli dla jej platformy jest wyższy numer kompilacji, pokazuje
komunikat „Dostępna jest nowa wersja … — Pobierz”, a w Ustawieniach → O
aplikacji przycisk pobierania. Przycisk otwiera instalator w przeglądarce.
Web aktualizuje się sam. iOS dostanie wpis `ios` dopiero z linkiem do App
Store / TestFlight.

Numer kompilacji = numer przebiegu workflow (rośnie sam). Wersję (`0.1.0`)
zmienia się w `apps/client/pubspec.yaml`.

## Jednorazowa konfiguracja

1. **Klucz Androida** (najważniejsze — zgubiony klucz = brak aktualizacji
   dla zainstalowanych aplikacji):
   ```
   keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
   Zrób kopię pliku i hasła w bezpiecznym miejscu. W GitHub → Settings →
   Secrets and variables → Actions → Secrets dodaj:
   `ANDROID_KEYSTORE_BASE64` (wynik `base64 -w0 upload-keystore.jks`, na
   Windows: `[Convert]::ToBase64String([IO.File]::ReadAllBytes("upload-keystore.jks"))`),
   `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` (`upload`),
   `ANDROID_KEY_PASSWORD` (to samo hasło, jeśli nie ustawiono osobnego).
2. **Cloudflare R2**: Dashboard → R2 → utwórz bucket `sviniarski-downloads`
   → Settings → Custom Domains → `download.sviniarskico.com`. Do tokenu
   `CLOUDFLARE_API_TOKEN` dodaj uprawnienie *Workers R2 Storage: Edit*.
3. **Zmienne** (… → Variables): `DOWNLOADS_BUCKET=sviniarski-downloads`,
   `DOWNLOADS_URL=https://download.sviniarskico.com`.

Dopiero od kompilacji zbudowanej z ustawionym `DOWNLOADS_URL` aplikacja
wie, skąd sprawdzać aktualizacje — pierwszą wersję na stronę z instalkami
zbuduj więc po kroku 3.

## Podpisywanie (opcjonalnie, później)

- Windows: bez certyfikatu SmartScreen pokazuje „Nieznany wydawca” (Więcej
  informacji → Uruchom mimo to). Podpis: np. Azure Trusted Signing.
- macOS: bez konta Apple Developer (99 USD/rok) przy pierwszym
  uruchomieniu trzeba zezwolić w Ustawieniach systemowych → Prywatność i
  ochrona. Z kontem można dodać podpis i notaryzację.
- iOS: tylko przez App Store / TestFlight (konto Apple Developer).
