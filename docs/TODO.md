# TODO — odłożone sprawy

Rzeczy świadomie odłożone na później. Odhaczaj `[x]`, gdy zrobione.

## Poczta (maile z Supabase)
- [x] Domena `sviniarskico.com` kupiona w Cloudflare Registrar (odnowienie automatyczne).
- [x] Własny SMTP: Resend (region UE), nadawca „Sviniarski & Co.” `<no-reply@sviniarskico.com>`; DKIM i DMARC (`p=none`, raporty w Cloudflare DMARC Management).
- [ ] Po kilku tygodniach raportów DMARC bez błędów: zaostrzyć politykę do `p=quarantine`.
- [ ] Usunąć hasło aplikacji Gmaila (myaccount.google.com → Hasła do aplikacji) — nie jest już używane.
- [ ] Supabase → Storage: publiczny bucket `brand`, wgrać `supabase/templates/assets/logo-email.png`.
- [ ] Supabase → Authentication → Emails → Templates: wkleić 6 szablonów z `supabase/templates/` + tematy z `subjects.txt`.
- [ ] Sprawdzić prawdziwym mailem, czy wybór języka (`.Data.locale`) w szablonach działa.
- [ ] Przed wpuszczeniem innych użytkowników: włączyć z powrotem „Confirm email” w Supabase.

## Integracje
- [ ] Supla: podłączyć własne konto jako zwykły użytkownik (token osobisty) i sprawdzić nazwy akcji / pola stanu na żywo.
- [ ] Supla OAuth: zarejestrować aplikację w cloud.supla.org, wpisać `SUPLA_CLIENT_ID` / `SUPLA_CLIENT_SECRET`; redirect `{HUB_PUBLIC_URL}/v1/integrations/supla/callback`.
- [ ] eWeLink: konto deweloperskie na dev.ewelink.cc (faza 3) — sprawdzić aktualne limity/plany API.

## Hub / wdrożenie
- [ ] Wybrać sprzęt dla Huba (Raspberry Pi 5 / mini-PC) albo Oracle Cloud Always Free.
- [ ] Cloudflare Tunnel na własnej domenie (`hub.<domena>`), `HUB_PUBLIC_URL` i `CORS_ORIGINS` na produkcyjne adresy.
- [ ] Lokalnie Hub nasłuchuje na wszystkich interfejsach (`HOST=0.0.0.0`) — na serwerze zostawić, ale port wystawiać tylko przez tunel.
- [ ] Plan Pro Supabase (backupy, brak usypiania), gdy pojawią się prawdziwi użytkownicy.

## Środowisko deweloperskie
- [ ] Przenieść Fluttera z `C:\Program Files\flutter` do ścieżki bez spacji (np. `C:\dev\flutter`).
- [ ] Włączyć Tryb dewelopera Windows (budowanie wersji desktop).
