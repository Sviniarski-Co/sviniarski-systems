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
- [ ] Supabase → URL Configuration: Site URL `https://systems.sviniarskico.com`, Redirect URLs: `https://systems.sviniarskico.com`, `http://localhost:5173`, `sviniarski://login-callback` (bez tego logowanie Google na telefonie wraca na localhost).
- [ ] Google Cloud → Klienci → Autoryzowane źródła JavaScriptu: dodać `https://systems.sviniarskico.com`.
- [ ] Przed wpuszczeniem innych użytkowników: włączyć z powrotem „Confirm email” w Supabase.

## Integracje
- [ ] Supla: podłączyć własne konto jako zwykły użytkownik (token osobisty) i sprawdzić nazwy akcji / pola stanu na żywo.
- [ ] Supla OAuth: zarejestrować aplikację w cloud.supla.org, wpisać `SUPLA_CLIENT_ID` / `SUPLA_CLIENT_SECRET`; redirect `{HUB_PUBLIC_URL}/v1/integrations/supla/callback`.
- [ ] eWeLink: konto deweloperskie na dev.ewelink.cc (faza 3) — sprawdzić aktualne limity/plany API.

## Hub / wdrożenie
- [ ] Wybrać sprzęt dla Huba (Raspberry Pi 5 / mini-PC) albo Oracle Cloud Always Free.
- [x] Cloudflare Tunnel `sviniarski-hub` (usługa Windows na komputerze) → `https://hub.sviniarskico.com`; `HUB_PUBLIC_URL` i `CORS_ORIGINS` ustawione.
- [x] Aplikacja webowa na Cloudflare Pages → `https://systems.sviniarskico.com` (na razie ręczny upload `apps/client/build/web`).
- [ ] Hub startuje sam w tle razem z Windowsem (do czasu przeniesienia na stały sprzęt).
- [ ] Automatyczne wdrażanie aplikacji: GitHub Actions → `flutter build web` → Cloudflare Pages (zamiast ręcznego uploadu).
- [x] Strona firmy `sviniarskico.com` i `www` — Cloudflare Workers (statyczne pliki), wdrożenie: `cd sites && npx wrangler deploy`.
- [x] Maile na `kontakt@` jako estetyczne powiadomienie (`services/mail-worker`, Email Routing → Worker `sviniarski-mail`).
- [ ] Polityka prywatności (`sviniarskico.com/privacy`) → publikacja logowania Google dla wszystkich.
- [ ] Lokalnie Hub nasłuchuje na wszystkich interfejsach (`HOST=0.0.0.0`) — na serwerze zostawić, ale port wystawiać tylko przez tunel.
- [ ] Plan Pro Supabase (backupy, brak usypiania), gdy pojawią się prawdziwi użytkownicy.

## Sprawy prawne

- [x] Licencja zastrzeżona (`LICENSE`, „All rights reserved”) i regulamin w aplikacji (`/terms`, link na ekranie logowania i w Ustawieniach → O aplikacji).
- [x] Skrzynka `kontakt@sviniarskico.com` — Cloudflare Email Routing → Gmail (filtr „nigdy do spamu”).
- [x] Polityka prywatności `sviniarskico.com/privacy` (PL/EN, wspólna dla firmy, sekcja Sviniarski Systems z danymi Google / Limited Use); link na stronie i w aplikacji.
- [ ] Google: Search Console (weryfikacja domeny), Branding (strona główna, polityka, regulamin), „Publish app”.
- [ ] Usuwanie konta z poziomu aplikacji (wymaga tego App Store i Google Play; teraz regulamin kieruje na e-mail).
- [ ] Mail do zespołu SUPLA: publiczny klient OAuth i zgoda na logo.
- [ ] eWeLink: konto deweloperskie, zapytanie do CoolKit (bd@coolkit.cn) o plan Enterprise i obsługiwane marki.
- [ ] Rejestracja działalności, a przed płatną wersją przegląd regulaminu i polityki przez prawnika.

## Środowisko deweloperskie
- [ ] Przenieść Fluttera z `C:\Program Files\flutter` do ścieżki bez spacji (np. `C:\dev\flutter`).
- [ ] Włączyć Tryb dewelopera Windows (budowanie wersji desktop).
