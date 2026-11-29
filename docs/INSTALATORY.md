# Instalatory aplikacji i aktualizacje

Workflow `.github/workflows/apps.yml` („Apps”) po każdym pushu na `main`,
który zmienia `apps/client/**`, buduje:

| Platforma | Plik |
|---|---|
| Windows | `SviniarskiSystems-Windows-Setup.exe` (Inno Setup, bez admina) |
| Android | `SviniarskiSystems-Android.apk` |
| macOS | `SviniarskiSystems-macOS.zip` (niepodpisany) |
| iOS | nie budujemy (wymaga płatnego konta Apple Developer) |
| Web | systems.sviniarskico.com — workflow „Deploy”, jak dotąd |

Każdy przebieg tworzy GitHub Release `app-v<wersja>-<build>` z tymi plikami
i `latest.json`. Repo jest publiczne, więc stałe linki do najnowszej wersji
(np. na stronę z instalkami) to:

```
https://github.com/Sviniarski-Co/sviniarski-systems/releases/latest/download/SviniarskiSystems-Windows-Setup.exe
https://github.com/Sviniarski-Co/sviniarski-systems/releases/latest/download/SviniarskiSystems-Android.apk
https://github.com/Sviniarski-Co/sviniarski-systems/releases/latest/download/SviniarskiSystems-macOS.zip
https://github.com/Sviniarski-Co/sviniarski-systems/releases/latest/download/latest.json
```

## Powiadomienie o aktualizacji

Aplikacja (Windows, Android, macOS) przy starcie i co 6 godzin pobiera
`latest.json`. Jeśli dla jej platformy jest wyższy numer kompilacji, pokazuje
komunikat „Dostępna jest nowa wersja … — Pobierz”, a w Ustawieniach → O
aplikacji przycisk pobierania. Przycisk otwiera instalator w przeglądarce.
Web aktualizuje się sam.

Numer kompilacji = numer przebiegu workflow (rośnie sam). Wersję (`0.1.0`)
zmienia się w `apps/client/pubspec.yaml`.

## Klucz Androida

Sekrety `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`,
`ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` (Settings → Secrets and variables
→ Actions). Plik klucza i hasło trzymaj w kopii zapasowej — zgubiony klucz
oznacza brak aktualizacji dla zainstalowanych aplikacji. Bez sekretów APK
jest podpisany kluczem debug, a wydanie oznaczone jako pre-release.

Nowy klucz (tylko jeśli nie ma żadnego):
```
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 4096 -validity 10000 -alias upload
```

## Ostrzeżenia przy instalacji

- Windows: bez certyfikatu SmartScreen pokazuje „Nieznany wydawca” (Więcej
  informacji → Uruchom mimo to).
- macOS: bez konta Apple Developer przy pierwszym uruchomieniu trzeba
  zezwolić w Ustawieniach systemowych → Prywatność i ochrona.
- Android: telefon poprosi o zgodę na instalację z przeglądarki.
