# Pełne pokrycie API — Supla i eWeLink

Cel: aplikacja udostępnia **wszystko, co oferują publiczne API** Supla Cloud i eWeLink Open API.
Dokument jest listą kontrolną: każda funkcja API ma status i miejsce w aplikacji.

Legenda: ✅ jest · 🟡 częściowo · ❌ brak (do zrobienia) · ⛔ API tego nie udostępnia

Źródła (stan na 2026-11-23): OpenAPI Supla Cloud 2.3.0 + wiki SUPLA/supla-cloud;
CoolKit-Technologies/eWeLink-API (en/*.md). Pozycje oznaczone *(wiki)* lub *(niepewne)*
trzeba potwierdzić na prawdziwym koncie.

---

## 1. Supla Cloud API

### 1.1 Konto i połączenie
| Funkcja API | Endpoint | Status | Gdzie w aplikacji |
|---|---|---|---|
| Token osobisty | — | ✅ | Integracje → Supla |
| OAuth (broker cloud.supla.org, refresh) | /oauth/v2/* | ✅ (wymaga rejestracji aplikacji) | Integracje → Supla |
| Dane konta (e-mail, strefa czasowa) | GET /users/current | 🟡 tylko e-mail | Supla → Konto |
| Zmiana strefy czasowej, zgody na rejestrację urządzeń/klientów, zmiana hasła | PATCH /users/current | ❌ | Supla → Konto |
| Informacje o tokenie i serwerze | GET /token-info, /server-info, /server-status | ❌ | Supla → Konto (diagnostyka, brakujące uprawnienia) |

### 1.2 Kanały — sterowanie (PATCH /channels/{id})
| Funkcja kanału | Stan | Akcje | Status |
|---|---|---|---|
| LIGHTSWITCH, POWERSWITCH, STAIRCASETIMER | on | TURN_ON/OFF, TOGGLE | ✅ |
| DIMMER | brightness | SET_RGBW (brightness), ON/OFF/TOGGLE | ✅ |
| RGBLIGHTING, DIMMERANDRGBLIGHTING | color, color_brightness, brightness | SET_RGBW (color, color_brightness, brightness, „random”) | 🟡 brak koloru |
| CONTROLLINGTHEROLLERSHUTTER, ROOFWINDOW *(wiki)* | shut, is_calibrating, hi | SHUT/REVEAL(%), REVEAL_PARTIALLY, SHUT_PARTIALLY, STOP, UP_OR_STOP, DOWN_OR_STOP, STEP_BY_STEP *(wiki)* | 🟡 brak części akcji i kalibracji |
| CONTROLLINGTHEGATE, GARAGEDOOR | hi, partial_hi | OPEN, CLOSE, OPEN_CLOSE | 🟡 brak OPEN/CLOSE osobno, partial_hi |
| CONTROLLINGTHEGATEWAYLOCK, DOORLOCK | hi | OPEN | ❌ (zamek/furtka) |
| VALVEOPENCLOSE *(wiki)* | — | OPEN, CLOSE | ❌ |
| THERMOSTAT, THERMOSTATHEATPOLHOMEPLUS *(wiki)* | — | ON/OFF/TOGGLE | ❌ |
| DIGIGLASS_HORIZONTAL/VERTICAL *(wiki)* | — | SET | ❌ |
| SCENE (sceny Supli) *(wiki)* | — | EXECUTE, INTERRUPT, INTERRUPT_AND_EXECUTE | ❌ |
| COPY (skopiuj stan innego kanału) *(wiki)* | — | COPY(sourceChannelId) | ❌ |
| READ (wymuś odczyt) | — | READ | ❌ |

### 1.3 Kanały — odczyty
| Funkcja | Pola | Status |
|---|---|---|
| THERMOMETER, HUMIDITY, HUMIDITYANDTEMPERATURE | temperature, humidity | ✅ |
| ELECTRICITYMETER | per faza: napięcie, prąd, moc czynna/bierna/pozorna, cos φ, kąt, częstotliwość, energie (4 rodzaje); koszt, cena, waluta | 🟡 tylko suma mocy |
| IC_ELECTRICITYMETER, IC_GASMETER, IC_WATERMETER, IC_HEATMETER | licznik, wartość, jednostka, koszt, cena | ❌ |
| Czujniki otwarcia (drzwi, okno, brama, garaż, roleta, furtka, dachowe) | hi | 🟡 jako „czujnik”, bez typu |
| NOLIQUIDSENSOR, MAILSENSOR | hi | 🟡 |
| DEPTH, DISTANCE | depth, distance | ❌ |
| WIND, PRESSURE, RAIN, WEIGHT, WEATHER_STATION | value | ❌ |
| VALVEPERCENTAGE, GENERAL_PURPOSE_MEASUREMENT, ACTION_TRIGGER *(wiki)* | nieudokumentowane | ❌ (pokażemy surowy stan) |
| Online/offline kanału | connected | ✅ |

### 1.4 Kanały — konfiguracja
| Funkcja API | Endpoint | Status |
|---|---|---|
| Nazwa, ikona, ukrycie, lokalizacja, funkcja kanału, parametry (param1–3, textParam1–3) | PUT /channels/{id} (+ 409 z listą skutków, confirm=true) | ❌ |
| Obsługiwane funkcje kanału | GET /channels/{id}?include=supportedFunctions | ❌ |
| Własne ikony (wgrywanie 1–4 obrazków) | /user-icons | ❌ |

### 1.5 Historia pomiarów
| Funkcja API | Endpoint | Status |
|---|---|---|
| Historia temperatury/wilgotności (do 5000 próbek) | GET /channels/{id}/measurement-logs | ❌ wykresy |
| Eksport CSV (zip) | GET /channels/{id}/measurement-logs-csv | ❌ |
| Historia liczników energii/gazu/wody | ⛔ brak w API → **Hub sam zapisuje próbki** (bonus) | ❌ |

### 1.6 Pozostałe zasoby
| Zasób | Operacje API | Status | Gdzie |
|---|---|---|---|
| Urządzenia IO | lista, szczegóły, nazwa/komentarz, włącz/wyłącz, lokalizacja, usuń | ❌ | Supla → Urządzenia |
| Grupy kanałów | lista, utwórz, edytuj, steruj (PATCH), usuń | ❌ | Supla → Grupy (+ jako kafelek) |
| Harmonogramy | lista z najbliższymi wykonaniami, utwórz (raz / co minutę / co godzinę / codziennie, cron), edytuj, włącz/wyłącz zbiorczo, usuń | ❌ | Supla → Harmonogramy |
| Linki bezpośrednie | lista, utwórz, edytuj, usuń, dziennik użycia | ❌ | Supla → Linki |
| Lokalizacje | lista, utwórz, edytuj (hasło, identyfikatory dostępu), usuń | ❌ | Supla → Lokalizacje |
| Identyfikatory dostępu | lista, utwórz, edytuj, usuń | ❌ | Supla → Dostęp |
| Aplikacje klienckie | lista (online), nazwa, włącz/wyłącz, identyfikator dostępu, usuń | ❌ | Supla → Aplikacje |

### 1.7 Czego API Supli nie udostępnia (⛔)
Rejestracja nowych urządzeń, aktualizacje firmware, tworzenie/edycja scen Supli (tylko
uruchamianie *(wiki)*), reakcje „jeśli → to”, powiadomienia push, webhooki, konfiguracja HVAC,
historia liczników. Te rzeczy pokrywają **nasze** sceny, automatyzacje (faza 6) i zapis historii w Hubie.

---

## 2. eWeLink Open API v2

### 2.1 Konto i połączenie
| Funkcja API | Endpoint | Status |
|---|---|---|
| Regiony (cn/as/us/eu) + wykrywanie regionu | /v2/utils/get-region | ❌ |
| OAuth 2.0 (strona zgody, wymiana kodu, odświeżanie) | c2ccdn…/oauth, /v2/user/oauth/token, /v2/user/refresh | ❌ |
| Podpisywanie żądań HMAC-SHA256, nagłówki X-CK-* | — | ❌ |
| Profil (nick, poziom konta Free/Advanced/Pro) | GET/POST /v2/user/profile | ❌ |
| Wylogowanie / odłączenie | DELETE /v2/user/logout, /v2/user/oauth/token | ❌ |
| Logowanie hasłem/SMS, rejestracja, reset hasła, usuwanie konta | /v2/user/* | ⛔ dla aplikacji zewnętrznych używamy OAuth (hasło eWeLink nie trafia do nas) |

### 2.2 Domy i pokoje eWeLink
| Funkcja API | Endpoint | Status |
|---|---|---|
| Lista domów i pokoi, bieżący dom | GET /v2/family | ❌ |
| Utwórz / zmień nazwę / usuń dom, przełącz bieżący | /v2/family, /v2/family/current | ❌ |
| Pokoje: utwórz, zmień nazwę, usuń, sortuj | /v2/family/room, /room/index | ❌ |
| Przenoszenie urządzeń między pokojami, sortowanie | /v2/family/room/thing, /thing/sort | ❌ |

### 2.3 Urządzenia
| Funkcja API | Endpoint | Status |
|---|---|---|
| Lista urządzeń i grup (stronicowanie, udostępnione) | GET/POST /v2/device/thing | ❌ |
| Odczyt stanu | GET /v2/device/thing/status | ❌ |
| Sterowanie (urządzenie lub grupa) | POST /v2/device/thing/status | ❌ |
| Sterowanie zbiorcze (do 10 naraz) | POST /v2/device/thing/batch-status | ❌ (użyjemy w scenach) |
| Zmiana nazwy i pokoju | POST /v2/device/update-info | ❌ |
| Usunięcie urządzenia | DELETE /v2/device | ❌ |
| Tagi | POST /v2/device/tags | ❌ |
| Ustawienia: powiadomienia, historia operacji, alarmy, limity kWh dzienne/miesięczne | POST /v2/device/settings | ❌ |
| Historia operacji (odczyt, czyszczenie) | GET/DELETE /v2/device/history | ❌ |
| Aktualizacje firmware (sprawdzenie + uruchomienie przez WebSocket) | /v2/device/ota/query + WS upgrade | ❌ |
| Dodanie urządzenia GSM (kod QR) | POST /v2/device/add-gsm | ❌ |
| Dodanie urządzenia Wi-Fi | /v2/device/add | ⛔ wymaga parowania, które jest zastrzeżone dla partnerów |

### 2.4 Grupy, udostępnianie, wiadomości
| Funkcja API | Endpoint | Status |
|---|---|---|
| Grupy: lista, utwórz, zmień nazwę, członkowie, usuń, sterowanie | /v2/device/group* | ❌ |
| Udostępnianie urządzeń (uprawnienia: tworzenie/edycja/usuwanie/włączanie harmonogramów), zmiana uprawnień, cofnięcie | /v2/device/share* | ❌ |
| Wiadomości i alarmy (udostępnienia, operacje, push, alarmy) | GET /v2/message/read | ❌ |

### 2.5 Czas rzeczywisty (WebSocket)
| Funkcja | Status |
|---|---|
| Dispatch → połączenie wss, handshake userOnline, heartbeat (Durable Object `Realtime`, `services/hub/src/live/`) | ✅ |
| Zmiany stanu na żywo (update), online/offline (sysmsg) | ✅ |
| Odczyt pojedynczego urządzenia przez WS (query) | ❌ |
| Sterowanie przez WebSocket (szybsze niż REST) | ❌ |

### 2.6 Harmonogramy urządzeń (w parametrach urządzenia)
| Rodzaj | Status |
|---|---|
| Jednorazowy, powtarzalny (cron), cykliczny włącz/wyłącz (duration), opóźnienie (delay) | ❌ |
| Włączanie/wyłączanie, edycja, usuwanie (limit ~8 aktywnych, 20 łącznie) | ❌ |

### 2.7 Typy urządzeń (UIID) — kontrolki w aplikacji
| Grupa | UIID | Funkcje | Status |
|---|---|---|---|
| Gniazdka/przełączniki 1–4 kanałowe (Wi-Fi, GSM, multi-channel) | 1–4, 6–9, 14, 24, 27, 29, 31, 77, 78, 81–84, 107, 138–141, 160–163 | włącz/wyłącz per kanał, impuls (inching) z czasem, stan po zaniku zasilania, dioda sieci | ❌ |
| Pomiar energii | 5, 32, 182, 226, 283, 286, 289, 290, 294, 295 | moc, napięcie, prąd, kWh (bieżące, 100 dni), alarmy przeciążenia, wyłącznik nadprądowy, 3 fazy | ❌ |
| Termostat/czujnik TH | 15 | temperatura, wilgotność, tryb termostatu/higrostatu, progi (targets), auto | ❌ |
| Światła CCT | 16, 44, 52, 57, 103, 135, 1257, 1258 | jasność, barwa, tryby (biały, czytanie, nocny…) | ❌ |
| Światła RGB / RGBCW / taśmy | 22, 33, 56, 59, 104, 136, 137, 157, 159, 173, 3258 | kolor, jasność, barwa, tryby i efekty, szybkość, muzyka (czułość) | ❌ |
| Ściemniacze | 36 | jasność 10–100 | ❌ |
| Wentylatory | 17, 34, 169 | prędkość 1–3, tryby, oscylacja, światło | ❌ |
| Nawilżacz, dyfuzor | 19, 25 | tryby, poziom, podświetlenie, brak wody | ❌ |
| Rolety | 91, 165 (tryb silnika) | otwórz/zamknij/stop/pozycja | ❌ |
| Mostek RF 433 | 28, 90 | nauka pilotów, wysyłanie kodów, wyzwalacze | ❌ |
| Czujniki | 102, 154, 1000, 1770, 2026, 3026, 4026, 5026, 7002, 7003 | drzwi/okno, ruch, zalanie, dym, temp./wilg., przycisk (klik/podwójny/długi), bateria | ❌ |
| Bramki i pozostałe (Zigbee, IR, kamery, klimatyzacja Midea, panele) | 66, 109, 142, 168, 170–172, 174, 177 | wg dokumentacji — pełne protokoły tylko dla płatnych APPID | ❌ (surowy stan + przełącznik, jeśli jest) |

### 2.8 Czego API eWeLink nie udostępnia (⛔)
Parowanie nowych urządzeń Wi-Fi, sceny eWeLink („not yet open”), kamery (strumień), statystyki
z aplikacji eWeLink. **Limity API**: min. 500 ms między wywołaniami i 300 wywołań / 5 min na IP;
darmowy APPID: 50 000 wywołań / miesiąc / region → dlatego stan bierzemy z WebSocket, nie odpytujemy.

---

## 3. Plan wdrożenia

**Etap A — fundament (wspólny dla obu marek)**
1. Rozszerzony model urządzenia: kanały wielokanałowe, kolor RGB, barwa, prędkość wentylatora,
   tryby, pomiary energii (fazy), liczniki, bateria, kalibracja, czujniki z typem.
2. Ekran szczegółów urządzenia: wszystkie kontrolki, odczyty, historia, ustawienia, harmonogramy.
3. Sekcja „Zarządzaj” przy każdej integracji (zasoby specyficzne dla dostawcy).
4. Hub: zapis historii odczytów (energia, temperatura) do własnej tabeli — wykresy także tam,
   gdzie API historii nie daje.

**Etap B — Supla, wszystko z API**
B1 wszystkie funkcje i akcje kanałów · B2 konfiguracja kanałów i ikony · B3 historia + CSV ·
B4 grupy kanałów · B5 harmonogramy · B6 urządzenia IO, lokalizacje, identyfikatory dostępu,
aplikacje klienckie · B7 linki bezpośrednie + dziennik · B8 konto (strefa czasowa, zgody, hasło).

**Etap C — eWeLink, wszystko z API**
C1 OAuth + podpisy + regiony · C2 lista urządzeń + WebSocket (stan na żywo, online/offline) ·
C3 kontrolki dla wszystkich UIID · C4 zarządzanie urządzeniem (nazwa, pokój, usuwanie, tagi,
ustawienia, alarmy kWh) · C5 harmonogramy · C6 grupy · C7 udostępnianie · C8 historia operacji,
wiadomości, OTA · C9 domy i pokoje eWeLink ↔ pokoje w aplikacji.

**Weryfikacja**: kod piszemy na podstawie dokumentacji i testujemy na nagranych odpowiedziach API.
Pozycje oznaczone *(wiki)* / *(niepewne)* oraz parametry UIID trzeba potwierdzić na prawdziwych
kontach (Supla: token osobisty; eWeLink: darmowe konto deweloperskie + konto użytkownika).
