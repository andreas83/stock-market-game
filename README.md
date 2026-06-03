# Ticker — Stock Market Game

A modern rewrite of an old PHP stock-market game as a **Flutter mobile app**
backed by a **Nuxt/Nitro** server. Trade fictional companies with play money,
watch realtime simulated price charts, and climb the leaderboard. A casual
events-betting feature is planned (see Roadmap).

> The original PHP 5 application is preserved under [`legacy/`](./legacy) for
> reference.

## Architecture

```
┌─────────────────────────┐         REST (JSON)         ┌──────────────────────────┐
│   Flutter app (/mobile)  │  ───────────────────────▶   │   Nuxt 4 / Nitro server   │
│                          │                              │        (repo root)        │
│  • go_router navigation  │  ◀───────────────────────   │                           │
│  • Provider state        │     WebSocket (live ticks)   │  • Simulated price engine │
│  • dio API client        │                              │  • SQLite + Drizzle ORM   │
│  • fl_chart charts        │                             │  • Token + cookie auth    │
└─────────────────────────┘                              └──────────────────────────┘
```

- **Backend** (`/server`, this Nuxt project): Nitro server exposing a REST API
  and a WebSocket feed. A server-side simulation engine ticks every company's
  price every 4s (drift + random shock), persists the tick, and broadcasts it.
  Data lives in SQLite via Drizzle ORM. Auth supports both a bearer token
  (mobile) and an httpOnly session cookie (browser).
- **Client** (`/mobile`): a Flutter app for **Android & iOS**. Talks to the
  backend over REST and subscribes to the WebSocket for live prices.

Money is stored and transmitted as **integer cents** everywhere; formatting
happens only at display time.

## Backend — getting started

Requires Node 20+.

```bash
npm install
npm run db:generate     # generate Drizzle migration from the schema (committed)
npm run db:migrate      # apply migrations -> .data/game.db
npm run db:seed         # seed 8 companies, 7d of price history, a demo user
npm run dev             # http://localhost:3000
```

Demo account: **demo / password123**

### API surface

| Method | Path | Auth | Description |
| ------ | ---- | ---- | ----------- |
| POST | `/api/auth/register` | – | Create account, returns `{ user, token }` |
| POST | `/api/auth/login` | – | Login, returns `{ user, token }` |
| POST | `/api/auth/logout` | ✓ | Destroy session |
| GET  | `/api/auth/me` | – | Current user or `null` |
| GET  | `/api/companies` | – | List companies + 24h change |
| GET  | `/api/companies/:ticker` | – | Company detail |
| GET  | `/api/companies/:ticker/prices?range=1h\|24h\|7d\|30d\|all` | – | Price history for charts |
| POST | `/api/trade` | ✓ | Buy/sell `{ ticker, side, quantity }` |
| GET  | `/api/portfolio` | ✓ | Cash, positions (mark-to-market), equity |
| GET  | `/api/transactions` | ✓ | Trade history |
| GET  | `/api/leaderboard` | – | Users ranked by equity |
| GET  | `/api/betting/markets` | – | Betting markets (stub) |
| WS   | `/ws/market` | – | Realtime price ticks |

Authenticated requests send `Authorization: Bearer <token>` (mobile) or the
session cookie (browser).

## Mobile app — getting started

Requires the Flutter SDK (3.44+).

```bash
cd mobile
flutter pub get
flutter analyze        # static analysis
flutter test           # unit tests

# Run against a locally-running backend:
#  • Android emulator: 10.0.2.2 maps to host localhost (default)
#  • iOS simulator:    use localhost
#  • Physical device:  use your machine's LAN IP
flutter run --dart-define=API_BASE=http://10.0.2.2:3000
```

The API base URL is overridable at build/run time via
`--dart-define=API_BASE=...` (see `mobile/lib/config.dart`).

### Screens
- **Market** — live-updating list of all companies.
- **Company detail** — realtime chart with range selector + buy/sell.
- **Portfolio** — equity, holdings (live P/L), recent activity.
- **Leaderboard** — players ranked by total equity.
- **Betting** — placeholder for the upcoming events-betting feature.

## Roadmap

- [ ] **Casual events betting.** An external service ingests current events and
      generates betting markets (e.g. *"Will ACME close up today?"*). Users
      stake play money on outcomes; a resolver settles markets and pays out.
      The data model (`betting_markets`, `bets`) and a stub API already exist.
- [ ] Web socket auth + per-symbol subscriptions.
- [ ] Watchlists, search, sector filters.
- [ ] Social features from the original (chat, messages, profile walls).
- [ ] Push notifications for price alerts and market resolutions.

## Notes for this environment

- This was developed on Claude Code on the web (Linux). Backend (API + WS +
  trading) is verified end-to-end. The Flutter app passes `flutter analyze`
  (clean) and `flutter test`.
- An Android APK could not be built here because the environment's network
  allowlist blocks the Android SDK download (`dl.google.com`). Build the APK on
  a machine with the Android SDK via `flutter build apk`.
- iOS builds require macOS + Xcode.

## License

GPL-2.0 (inherited from the original project). Original author: Andreas Beder.
