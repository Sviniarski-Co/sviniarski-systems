<div align="center">

<img src="docs/assets/logo.webp" alt="Sviniarski Systems Logo" width="200"/>

# Sviniarski </br> S Y S T E M S


[![Flutter](https://img.shields.io/badge/Flutter-3.47-02569B?style=flat-square&logo=flutter&logoColor=white)](https://flutter.dev/)
[![Dart](https://img.shields.io/badge/Dart-3.13-0175C2?style=flat-square&logo=dart&logoColor=white)](https://dart.dev/)
[![TypeScript](https://img.shields.io/badge/TypeScript-7-3178C6?style=flat-square&logo=typescript&logoColor=white)](https://www.typescriptlang.org/)
[![Cloudflare Workers](https://img.shields.io/badge/Cloudflare-Workers%20%C2%B7%20Durable%20Objects-F38020?style=flat-square&logo=cloudflare&logoColor=white)](https://developers.cloudflare.com/workers/)
[![Hono](https://img.shields.io/badge/Hono-4-E36002?style=flat-square&logo=hono&logoColor=white)](https://hono.dev/)
[![Python](https://img.shields.io/badge/Python-3.13-3776AB?style=flat-square&logo=python&logoColor=white)](https://www.python.org/)
[![FastAPI](https://img.shields.io/badge/FastAPI-0.115-009688?style=flat-square&logo=fastapi&logoColor=white)](https://fastapi.tiangolo.com/)
[![pandas](https://img.shields.io/badge/pandas-2.2-150458?style=flat-square&logo=pandas&logoColor=white)](https://pandas.pydata.org/)
[![Riverpod](https://img.shields.io/badge/Riverpod-3-00B4AB?style=flat-square)](https://riverpod.dev/)
[![Supabase](https://img.shields.io/badge/Supabase-Postgres%20%C2%B7%20Auth%20%C2%B7%20Realtime%20%C2%B7%20Storage-3FCF8E?style=flat-square&logo=supabase&logoColor=white)](https://supabase.com/)
[![Cloudflare Workers AI](https://img.shields.io/badge/Cloudflare-Workers%20AI-F38020?style=flat-square&logo=cloudflare&logoColor=white)](https://developers.cloudflare.com/workers-ai/)
[![MLflow](https://img.shields.io/badge/MLflow-3.18-0194E2?style=flat-square&logo=mlflow&logoColor=white)](https://mlflow.org/)
[![Supla](https://img.shields.io/badge/Supla-Cloud%20API-1F9A55?style=flat-square)](https://www.supla.org/)
[![eWeLink](https://img.shields.io/badge/eWeLink-in%20progress-1E88E5?style=flat-square)](https://dev.ewelink.cc/)
[![Imou](https://img.shields.io/badge/Imou-cameras-FF6A00?style=flat-square)](https://open.imoulife.com/)
[![GitHub Actions](https://img.shields.io/badge/GitHub%20Actions-CI%20%C2%B7%20CD%20%C2%B7%20installers-2088FF?style=flat-square&logo=githubactions&logoColor=white)](.github/workflows)
[![License: Proprietary](https://img.shields.io/badge/License-Proprietary%20%C2%B7%20All%20rights%20reserved-B71C1C?style=flat-square)](LICENSE)

**Sviniarski Systems** is one app for the whole smart home: it brings **Supla** and **eWeLink** devices (and Imou cameras) together in one place, ad-free, on the web, Windows, macOS and Android. Rooms, scenes and an AI assistant work across brands, accessibility is one tap away on every screen, and your profile, appearance and settings follow your account to every device you sign in on.

[Source Code](https://github.com/1xnmx1/sviniarski-systems) · [Download](https://github.com/1xnmx1/sviniarski-systems/releases/latest) · [API coverage](docs/INTEGRATIONS-PARITY.md) · [Backlog](docs/TODO.md)

</div>

> [!CAUTION]
> **Proprietary software. All rights reserved.** This repository is public **for viewing only**. It is **not open source**: you may not copy, modify, compile, run, host, distribute or reuse any part of it, or use it to train AI models, without prior written permission. Forks are bound by the same terms. See [LICENSE](LICENSE). Permission requests: kontakt@sviniarskico.com

## Technology Stack

| Layer | Technologies |
|---|---|
| **Languages** | Dart, TypeScript, Python, SQL |
| **App** | Flutter 3.47 (web, Windows, macOS, Android), Riverpod 3, go_router, fl_chart, flutter_svg (official Supla and eWeLink logos), file_picker (profile photos), speech_to_text and flutter_tts (voice assistant), url_launcher, Google Fonts, gen-l10n (Polish, English, German, Ukrainian); checks for new versions and offers the installer |
| **Backend ("Hub")** | Cloudflare Workers, Hono 4, Zod 4, supabase-js, a Durable Object scheduler with a cron safety net; Supla, eWeLink and Imou (cameras) connectors, state sync every 15 s, history sampler, automations queue, AI assistant |
| **Analytics** | Postgres SQL functions: chart series, daily usage and cost, hourly profiles, energy forecasts and anomaly detection, computed next to the data; a reference implementation in Python 3.13 (pandas, NumPy, FastAPI) checks them result for result and trains and backtests the forecast |
| **Data & accounts** | Supabase: Postgres, Auth (many devices at once, Google OAuth, TOTP multi-factor), Realtime, Storage (profile photos, per-user folders), Row Level Security, column-level GRANTs, SQL functions and triggers |
| **AI** | Cloudflare Workers AI, Mistral Small 3.1 24B; OpenAI-compatible API, so the provider is a one-line change |
| **Observability & evaluation** | Cloudflare Workers Logs (structured JSON, never the conversation); MLflow 3.18: an evaluation suite of 25 conversations with every model call traced (`mlflow-tracing`) and logged as MLflow runs, energy-forecast backtests with the model registered in the MLflow Model Registry |
| **Security** | Two-step sign-in (TOTP) enforced by the database and the Hub, not just the app; AES-256-GCM for integration tokens, HMAC-signed OAuth `state`, explicit GRANTs and RLS policies, per-user AI rate limit shared by every Hub instance (Durable Object), analytics functions callable only with the Hub's key |
| **Deployment** | Everything on Cloudflare, no server to maintain: the web app on Pages, the company site and the documents site (docs.sviniarskico.com) on Workers static assets, the Hub on Workers with a Durable Object that wakes every 15 seconds, contact e-mail parsed by an Email Worker (postal-mime); the database on Supabase |
| **CI/CD** | GitHub Actions: tests on every pull request; every merge deploys only the parts that changed (app, Hub, sites, mail worker) and builds the Windows installer (Inno Setup), the signed Android APK and the macOS app, published in [GitHub Releases](https://github.com/1xnmx1/sviniarski-systems/releases) with a `latest.json` the apps read to announce updates |
| **Testing** | `node:test` (80 Hub tests, 7 mail-worker tests), `pytest` (16 analytics tests), `flutter_test` (139 app tests), migrations and RLS policies verified on a real Postgres engine (PGlite) |

## The Problem

A smart home quickly turns into a collection of apps: Supla for the gate, blinds and energy meter, eWeLink for sockets and sensors, each with its own look, its own account and its own ads. None of them knows about the other, so a simple "Leaving home" scene that turns off the lights from both systems and closes the gate is impossible.

These apps also rarely think about the whole family. An older person needs large text and high contrast, a child needs simple buttons, a guest only needs to look. Nobody wants to learn three apps just to close the garage.

---

## Our Solution

Sviniarski Systems merges every system into one coherent home. You sign in once, and your connected integrations are instantly available on every device you use.

| Part | Role |
|---|---|
| **Flutter app** | One codebase for every platform; controls depend on the device type, not the brand |
| **Hub** | Talks to the Supla and eWeLink APIs, syncs state, runs scenes, records reading history and powers the AI assistant |
| **Supabase** | Accounts, homes, members, rooms, scenes and devices, with permissions enforced in the database itself |

> **Privacy is built in, not bolted on.** Supla and eWeLink tokens are encrypted in the Hub and never reach the app. Simple commands are understood by a local parser on the device. The AI model only receives the question and the home state under short aliases (`d1`, `r1`, `s1`): no e-mails, no database IDs, no tokens, and the provider does not train on this data.

---

## The Working Prototype

| Feature | What it does |
|---|---|
| **Sign-in options** | E-mail and password or **Sign in with Google**, both leading to the same account with the same rules; optional **two-step sign-in** with any authenticator app (Google Authenticator, Microsoft Authenticator, 1Password) set up by scanning a QR code and turned off only with a current code |
| **Accounts & homes** | Sign in on many devices at once, multiple homes, roles (owner, admin, member, child, guest), one-time invite codes |
| **Your profile** | Profile photo, nickname, e-mail change with confirmation, password change verified against the current one (accounts created with Google set a password with a code sent by e-mail); shown in the side menu (photo, nickname, settings) and in the top bar on phones |
| **Settings follow the account** | Theme, accent colour, text size, accessibility options, language and the selected home are stored in the profile and applied on every device right after signing in |
| **Accessibility on every screen** | One person icon in the top bar, at every screen size and on the sign-in page: text size, underline for all text, yellow-on-black high contrast, light / dark / OLED black theme, accent colour, reduced motion, 4 languages |
| **Official brand logos** | Supla and eWeLink logos on the sign-in page, integration cards, device tiles and filters, so you always see which system a device comes from |
| **Home history** | Last 7 days of who did what and when: device actions and scenes, state changes (open / closed, on / off, motion, connection) and changes to rooms, scenes, names and members, with filters; no temperatures or charts |
| **Live notices** | When two people use the app at once and one of them operates a device or runs a scene, the other sees a notice with their photo, name and the action |
| **Rooms & favourites** | Rooms with icons, device assignment, favourites on the dashboard, temperature and active-device count on every room card |
| **Cross-brand scenes** | Scene editor with "Use current state": set your home the way you like it and save it with one click |
| **Gate & garage, doorbell-style** | State from the opening sensor plus **Open**, **Step** (open → stop → close → stop) and **Close**; the app never guesses, it shows what the sensor reports |
| **Energy meter** | Every phase: voltage, current, active, reactive and apparent power, cos φ, frequency, energy; cost; 24 h / 7 day / 30 day charts, per-phase charts, daily usage with cost and a typical-day profile |
| **Forecast & anomalies** | Expected usage and bill for today and the whole month, plus highlighted periods of unusual consumption (e.g. something left on at night) |
| **Full Supla support** | Every channel function: lights, RGB with a colour picker, dimmers, roller blinds with step mode, gates, garages, locks, valves, thermostats, gas, water and heat meters, and sensors |
| **AI assistant** | Understands natural sentences ("make the kitchen cosy", "I'm going to bed"), controls devices, runs scenes, answers questions about the home and shows a **checkmark next to every action actually executed** |
| **Demo home** | Sample devices with a week of history, so you can try the app before connecting your own installation |

---

## Behind the Build

```
[Flutter: web / Windows / macOS / Android]
        │  Supabase Auth (JWT) + Realtime
        ▼
[Supabase: accounts, homes, rooms, scenes, devices, history (RLS)]
        ▲
        │ service-role key (Hub only)
[Sviniarski Hub: Cloudflare Workers + Durable Object scheduler] ──► [SQL analytics functions in Postgres]
   ├─ Supla Cloud API (personal token or OAuth2)
   ├─ eWeLink Open API (OAuth2), in progress
   ├─ Imou Open API (cameras)
   ├─ state sync every 15 s, history samples every 5 min
   └─ AI assistant → Cloudflare Workers AI
```

- **One device model for every brand.** The Hub translates Supla channels (and soon eWeLink devices) into shared types and capabilities. A Supla relay and a Sonoff socket look and behave the same, and scenes span both brands at once.
- **Permissions live in the database, not the app.** Every table has an RLS policy and explicit GRANTs. Members only see their own homes, the client cannot change device state behind the Hub's back, and nobody but the Hub can read the encrypted tokens.
- **Two-step sign-in that cannot be skipped.** After the password (or Google), an account with two-step sign-in only gets a partial session until the 6-digit code is entered. The app shows the code screen, but the real guard is elsewhere: a restrictive policy on every table, on photo uploads and on invites lets such a session see and change nothing, and the Hub refuses to control devices or run the assistant. Someone who only knows the password gets nowhere, even when calling the API directly. Turning two-step sign-in off asks for a current code, so an unlocked device alone is not enough, and checking the current password during a password change uses a separate one-off connection, so it never downgrades the session.
- **History written by the database, not the app.** State changes and settings changes are recorded by database triggers, so they are captured the same way whether they come from the app, the Hub, the assistant or another device, and only yes/no states are kept (open, closed, on, off, motion, connection), never readings like temperature. The app has no right to write or delete history entries, so nobody can forge or erase what happened. The Hub records commands with the device name at that moment and keeps 30 days of history; new entries reach every open app over Realtime.
- **Everything belongs to the account, not the device.** The profile (nickname, photo, preferences) is a database row the user may update only in permitted columns; the e-mail shown to housemates is copied by a trigger after a confirmed change, so it cannot be forged. Photos live in Supabase Storage under the user's own folder, writable by nobody else. The profile is read once on sign-in and then kept live over Realtime, so a new photo or nickname appears on every device at once.
- **The model never acts on its own.** It replies with strict JSON proposing actions. The Hub maps aliases to real IDs, checks that the device belongs to the home and that the user is allowed to control it, and only then executes the commands.
- **Every chart is computed next to the data.** One SQL function returns everything a chart screen needs: series, per-phase values, daily usage and cost, hourly profiles, forecasts and anomalies, so the Hub stays well within a Worker's tight CPU budget. The algorithms started in Python (pandas); a parity test runs both versions on the same synthetic data (phases, meter resets, glitches, gaps, a daylight-saving change) and they agree to the third decimal. The Hub checks that the user belongs to the device's home, and only the Hub's key may call the functions. Meter resets and data glitches are detected and ignored instead of producing absurd numbers.
- **History the API doesn't provide.** Supla's API does not expose energy-meter history, so the Hub records the readings itself and a SQL function aggregates them for charts (average, minimum, maximum, last value).
- **No server to babysit.** The Hub is a Cloudflare Worker. One Durable Object wakes every 15 seconds to sync device state and every 5 minutes to record readings, and a cron trigger restarts it if it ever stops. It runs on the free plan and keeps working when every computer at home is off.
- **Measured, not guessed.** An evaluation suite of 25 conversations on synthetic homes (control, scenes, questions, safety, navigation, accessibility, four languages) runs against the real model and logs pass rate, action accuracy, safety and latency to MLflow, so every change of model or prompt is compared by numbers.
- **Instant feedback.** Tiles show the predicted state right after a tap and hand over to the real state as soon as it arrives via Realtime. Pulse-controlled gates and blinds are the exception: there, the sensor always has the final word.

---

## Challenges and Discoveries

| Challenge | What we learned |
|---|---|
| **Gaps in vendor APIs** | Supla's public API has no meter history and no scene management, and eWeLink shares full device protocols only with paying partners. We mapped every function of both APIs in a [coverage table](docs/INTEGRATIONS-PARITY.md) and fill the gaps on our side. |
| **Choosing the AI model** | The first model "thought" for 10–27 seconds and cut its answers short. Benchmarking several models on a recreated home pointed to Mistral Small 3.1: answers in about one second with correct actions. The MLflow evaluation later confirmed it: a faster model scored 92% and, when asked "I'm leaving the house", sent a pulse to a closed garage, which would have opened it. |
| **A model that promises but doesn't act** | The model said "turning off" without sending an action, or switched on a "substitute" for a device that didn't exist. Clear rules in the prompt, a descriptive home context and a visible list of executed actions fixed it. |
| **Polish words in a simple parser** | "Przy**ciemn**ij światło" ("dim the light") switched the app to dark mode. Theme and navigation commands now require explicit keywords, and every such case has a test. |
| **A gate that stops by itself** | With pulse control you cannot predict what a tap will do. The app doesn't guess the state, it waits for the sensor, and Open and Close only send a pulse when it makes sense. |
| **Platform surprises** | A space in the Flutter install path broke native builds, and an empty JSON body on `DELETE` was rejected by the server. Each issue has a fix and an explanation in the commit history. |
| **Themes and accessibility in practice** | Underlining only links was not enough for people who rely on it, so the option now underlines every piece of text. Chip labels without a theme colour turned invisible (black on black) in dark mode; every label now takes its colour from the active theme. |
| **One account, two ways in** | The first password check signed the user in again, which replaced a code-verified session with a password-only one and sent the user back to the code screen. It now runs on a separate one-off connection. Accounts created with Google had no way to set a password; they now confirm it with a code sent by e-mail, so both ways of signing in work the same. |
| **A panel that must never vanish** | On narrow screens the user panel disappeared when the live profile stream was slow or failed. The profile is now read first, Realtime only adds updates, and until the data arrives the panel shows what is known from sign-in. |

---

## Getting Started

**Requirements:** Flutter 3.47+, Node.js 24+, a Supabase project (the free plan is enough).

```powershell
# App (without configuration it starts in offline mode with a demo home)
cd apps/client
flutter run -d chrome

# With the backend: copy env.example.json to env.json and fill it in
flutter run -d chrome --dart-define-from-file=env.json
```

```powershell
# Hub
cd services/hub
npm install
copy .env.example .env   # fill in the keys
npm run dev              # http://localhost:8787/health
npm test
```

**Database:** run the files in [`supabase/migrations`](supabase/migrations) in order in the Supabase SQL Editor.

**Supla:** in the app go to Integrations → Supla and paste a personal access token (Supla Cloud → My account → Integrations → Personal access tokens).

**AI assistant:** set `CLOUDFLARE_ACCOUNT_ID` and `CLOUDFLARE_AI_TOKEN` in `services/hub/.env` (dash.cloudflare.com → AI → Workers AI → Use REST API).

**Deploying the Hub:** `npm run deploy` in `services/hub` (Cloudflare Workers; settings in `wrangler.toml`). Set the secrets once with `npx wrangler secret put SUPABASE_SECRET_KEY`, and the same for `ENCRYPTION_KEY`, `CLOUDFLARE_ACCOUNT_ID` and `CLOUDFLARE_AI_TOKEN`.

**Analytics (Python reference):** production charts come from the SQL functions in `supabase/migrations`. To work on the algorithms, in `services/analytics` create a virtual environment (`python -m venv .venv`) and install `requirements.txt`. Train and evaluate the energy forecast with `python -m app.train`; run the tests with `pytest`.

**MLflow:** start a local server (`pip install mlflow`, then `mlflow server --port 5000`), set `MLFLOW_TRACKING_URI` in `services/hub/.env`, and run `npm run eval` (add `-- --model @cf/...` to compare models). Results appear as runs in the `sviniarski-assistant-eval` experiment.


<details>
<summary><b>Repository structure</b></summary>

```
apps/client/          Flutter app
services/hub/         Hub (Cloudflare Workers + TypeScript)
services/analytics/   Analytics reference and forecast training (pandas, MLflow)
services/mail-worker/ Email Worker for kontakt@sviniarskico.com
sites/                Company site and documents site (Cloudflare Workers)
supabase/migrations/  Database schema, RLS and SQL functions
supabase/templates/   Branded auth e-mail templates (4 languages)
docs/                 API coverage, backlog, installers, logo
.github/workflows/    Tests, deployment and app installers (GitHub Actions)
```

</details>

---

## Results and Next Steps

The whole product skeleton already works: accounts with profiles and settings that follow you between devices, homes with members, rooms, scenes, the AI assistant, full Supla control and an energy meter with charts. The Hub has 80 tests, the analytics reference 16, the app 139, the mail worker 7, and the database migrations and security policies are verified on a real Postgres engine. The MLflow evaluation of the AI assistant on the production model scores **25/25**: 100% action accuracy, 100% safety (no unrequested actions) and a median answer time of about 1.5 seconds.

### Current limitations

- Some Supla actions are documented only in the old wiki and still need confirming on a real installation
- The eWeLink integration is designed but not implemented yet
- Sign in with Google works on the web, Android and macOS; the Windows app still needs its own link handler
- No iOS version: distributing on iPhone requires a paid Apple Developer account

### Next steps

- [ ] Supla management: schedules, channel groups, direct links, IO devices, locations, channel configuration, CSV export
- [ ] eWeLink: OAuth, live state over WebSocket, every device type, timers, groups, sharing
- [ ] Cross-brand "if → then" automations and a home timeline
- [x] Voice control and spoken assistant replies
- [x] Installers for Windows, Android and macOS with in-app update notices

## License

Copyright (c) 2026 Sviniarski & Co. All rights reserved.

This is proprietary software. The repository being public does not make it open source: no part of it may be copied, modified, run, distributed, reused or used to train AI models without prior written permission; see [LICENSE](LICENSE). The app connects to SUPLA and eWeLink only through their official APIs, after the user authorizes it. SUPLA, eWeLink and other trademarks belong to their owners and are used only to name the services the app works with; Sviniarski Systems is not affiliated with them.

---

<div align="center">

Built by **Sviniarski Systems**

[Source Code](https://github.com/1xnmx1/sviniarski-systems)

</div>
