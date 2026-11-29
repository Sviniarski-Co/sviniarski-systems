# TODO — odłożone sprawy

Rzeczy świadomie odłożone na później. Odhaczaj `[x]`, gdy zrobione.

## Poczta (maile z Supabase)
- [x] Domena `sviniarskico.com` kupiona w Cloudflare Registrar (odnowienie automatyczne).
- [x] Własny SMTP: Resend (region UE), nadawca „Sviniarski & Co.” `<no-reply@sviniarskico.com>`; DKIM i DMARC (`p=none`, raporty w Cloudflare DMARC Management).
- [ ] Po kilku tygodniach raportów DMARC bez błędów: zaostrzyć politykę do `p=quarantine`.
- [ ] Usunąć hasło aplikacji Gmaila (myaccount.google.com → Hasła do aplikacji) — nie jest już używane.
- [x] Supabase → Storage: publiczny bucket `brand` z `logo-email.png` (aplikacja) i `company-email.png` (Sviniarski & Co.).
- [x] Supabase → Authentication → Emails → Templates: 6 szablonów z `supabase/templates/` + wielojęzyczne tematy z `subjects.txt`.
- [x] Sprawdzone prawdziwym mailem: logo, temat i treść w języku konta (aplikacja synchronizuje `locale` konta z językiem aplikacji).
- [x] Supabase → URL Configuration: Site URL `https://systems.sviniarskico.com`, Redirect URLs: `https://systems.sviniarskico.com`, `http://localhost:5173`, `sviniarski://login-callback` (bez tego logowanie Google na telefonie wraca na localhost).
- [ ] Google Cloud → Klienci → Autoryzowane źródła JavaScriptu: dodać `https://systems.sviniarskico.com`.
- [ ] Przed wpuszczeniem innych użytkowników: włączyć z powrotem „Confirm email” w Supabase.

## Integracje
- [ ] Supla: podłączyć własne konto jako zwykły użytkownik (token osobisty) i sprawdzić nazwy akcji / pola stanu na żywo.
- [ ] Supla OAuth: zarejestrować aplikację w cloud.supla.org, wpisać `SUPLA_CLIENT_ID` / `SUPLA_CLIENT_SECRET`; redirect `{HUB_PUBLIC_URL}/v1/integrations/supla/callback`.
- [ ] eWeLink: konto deweloperskie na dev.ewelink.cc (faza 3) — sprawdzić aktualne limity/plany API.

## Hub / wdrożenie
- [x] Hub na Cloudflare Workers → `https://hub.sviniarskico.com` (`cd services/hub && npm run deploy`); synchronizacja co 15 s i odczyty co 5 min przez Durable Object, wykresy liczą funkcje SQL w Supabase.
- [x] Usługa Windows `Cloudflared` (stary tunel) odinstalowana z komputera.
- [x] Tunel `sviniarski-hub` usunięty w Cloudflare (Networking → Tunnels).
- [x] Aplikacja webowa na Cloudflare Pages → `https://systems.sviniarskico.com` (na razie ręczny upload `apps/client/build/web`).
- [x] Automatyczne wdrażanie: GitHub Actions (`.github/workflows/deploy.yml`) — testy przy każdym pushu, wdrożenie zmienionych części po pushu na `main` (aplikacja, Hub, strona, poczta). Migracje SQL nadal ręcznie.
- [x] Strona firmy `sviniarskico.com` i `www` — Cloudflare Workers (statyczne pliki), wdrożenie: `cd sites && npx wrangler deploy`.
- [x] Maile na `kontakt@` jako estetyczne powiadomienie (`services/mail-worker`, Email Routing → Worker `sviniarski-mail`).
- [ ] Polityka prywatności (`docs.sviniarskico.com/privacy`) → publikacja logowania Google dla wszystkich.
- [ ] Plan Pro Supabase (backupy, brak usypiania), gdy pojawią się prawdziwi użytkownicy.

## Sprawy prawne

- [x] Licencja zastrzeżona (`LICENSE`, „All rights reserved”) i regulamin w aplikacji (`/terms`, link na ekranie logowania i w Ustawieniach → O aplikacji).
- [x] Skrzynka `kontakt@sviniarskico.com` — Cloudflare Email Routing → Gmail (filtr „nigdy do spamu”).
- [x] Dokumenty na `docs.sviniarskico.com` (osobny Worker `sviniarskico-docs`, `sites/wrangler.docs.toml`): spis treści, dokumenty wspólne i per aplikacja; regulamin generowany z aplikacji (`node sites/build-docs.mjs`); stare `sviniarskico.com/privacy` przekierowuje.
- [ ] Google Auth Platform → Branding: linki do polityki i regulaminu na `docs.sviniarskico.com`.
- [x] Polityka prywatności `docs.sviniarskico.com/privacy` (PL/EN, wspólna dla firmy, sekcja Sviniarski Systems z danymi Google / Limited Use); link na stronie i w aplikacji.
- [x] Google: Branding (strona główna, polityka, regulamin, bez logo) i aplikacja opublikowana (produkcja).
- [x] Jedno konto = jeden e-mail: łączenie platform potwierdzane raz hasłem, nowe konto z platformy musi ustawić hasło, zdjęcie z Google.
- [ ] Facebook (odłożone — weryfikacja SMS w Meta nie działa) i Microsoft (Entra): aplikacje w panelach + włączenie w Supabase; przyciski pojawią się same.
- [x] Usuwanie konta z poziomu aplikacji (Ustawienia → Konto → Usuń konto); regulamin 2026-11-25 z prośbą o ponowną akceptację.
- [x] „Nie pamiętam hasła” w aplikacji, automatyzacje „jeśli → to” (Zaawansowane → Automatyzacje), sterowanie głosem w asystencie.
- [ ] Mail do zespołu SUPLA: publiczny klient OAuth i zgoda na logo.
- [ ] eWeLink: konto deweloperskie, zapytanie do CoolKit (bd@coolkit.cn) o plan Enterprise i obsługiwane marki.
- [ ] Rejestracja działalności, a przed płatną wersją przegląd regulaminu i polityki przez prawnika.

## Środowisko deweloperskie
- [ ] Przenieść Fluttera z `C:\Program Files\flutter` do ścieżki bez spacji (np. `C:\dev\flutter`).
- [ ] Włączyć Tryb dewelopera Windows (budowanie wersji desktop).
