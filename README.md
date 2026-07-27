# Âgée — a care companion for the elderly, with the **Raha** voice layer

A mobile app that helps elderly patients take their medication, get help
instantly, and stay connected to a caretaker — with a hands-free voice assistant
(**Raha**) that understands mixed Urdu/English and can only ever perform a fixed,
safe set of commands.

> **Status:** Iteration 1 — role selection, sign up, sign in, and both
> dashboards (patient + caretaker), on an MVC frontend and backend with a
> working PostgreSQL setup.

## Tech stack

| Layer    | Choice                     | Lives in           |
|----------|----------------------------|--------------------|
| Frontend | Flutter + Dart (MVC)       | [`frontend/`](frontend) |
| Backend  | Node.js + Express (MVC)    | [`backend/`](backend)   |
| Database | PostgreSQL                 | [`backend/db/schema.sql`](backend/db/schema.sql) |
| Auth     | JWT + bcrypt, 3-role RBAC  | `backend/src/services`, `backend/src/middleware` |

See **[docs/architecture.md](docs/architecture.md)** for the full design
rationale and viva defence notes.

## Repository layout

Frontend and backend are fully separate applications — separate dependency
trees, separate run commands, one HTTP contract between them.

```
Agee/
├─ frontend/                  # Flutter app  (MVC)
│  └─ lib/
│     ├─ models/              # M — AppUser, UserRole, Medication, CareAlert
│     ├─ views/               # V — screens, grouped by feature
│     │   ├─ onboarding/  auth/  patient/  caretaker/
│     ├─ controllers/         # C — SessionController (ChangeNotifier)
│     ├─ services/            # API-facing logic (AuthService)
│     ├─ core/                # config, network client, theme, voice registry
│     └─ widgets/             # shared widgets used by more than one view
│
├─ backend/                   # Node + Express API  (MVC)
│  ├─ src/
│  │  ├─ models/              # M — data-access API, contains no SQL text
│  │  ├─ queries/             # the SQL catalogue: every statement, one place
│  │  ├─ views/               # V — JSON response serialisers
│  │  ├─ controllers/         # C — HTTP only: validate → service → view
│  │  ├─ services/            # business rules (auth, tokens)
│  │  ├─ validators/          # request validation
│  │  ├─ middleware/          # auth/RBAC guards, error funnel
│  │  ├─ routes/              # the route table
│  │  ├─ config/              # env validation, database pool
│  │  ├─ app.js               # builds the Express app (no side effects)
│  │  └─ server.js            # startup checks, listen, graceful shutdown
│  ├─ db/schema.sql           # idempotent PostgreSQL schema
│  └─ scripts/                # db:setup, db:seed, db:reset
│
└─ docs/architecture.md       # design rationale
```

### Why MVC in both halves

The same three responsibilities are separated on each side, so a change has one
obvious home:

- **Model** — how data is shaped and stored. A backend model exposes *what* can
  be asked for (`findById`, `existsByEmail`); the SQL for *how* sits in
  `src/queries/`. So a model reads as a contract, and every statement the app
  can issue is enumerated in one auditable place. Swapping the storage engine
  touches those two directories and nothing else.
- **View** — how data is presented. On the frontend these are screens; on the
  backend they are the JSON serialisers. Because no serialiser ever reads
  `password_hash`, it cannot leak by accident.
- **Controller** — orchestration. Backend controllers do exactly three things:
  validate, call a service, render a view. The Flutter `SessionController` holds
  all auth state so the views stay declarative.

## Getting started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.27+ (Dart bundled)
- Node.js ≥ 20
- PostgreSQL ≥ 14, running

### 1. Set up the backend and database

```bash
cd backend
npm install
npm run db:setup
```

`db:setup` is interactive and does everything in one pass: it asks for your
PostgreSQL **superuser** password (never echoed, never written to disk), then
creates an unprivileged `agee_app` role, creates the `agee` database, installs
the required extensions, applies `db/schema.sql`, and writes a `.env` with a
working `DATABASE_URL` and a freshly generated `JWT_SECRET`.

It is safe to re-run at any time.

Then load the demo accounts and start the API:

```bash
npm run db:seed
npm run dev
```

| Account | Email | Password |
|---------|-------|----------|
| Patient | `patient@agee.test` | `Agee1234` |
| Caretaker | `caretaker@agee.test` | `Agee1234` |
| Admin | `admin@agee.test` | `Agee1234` |

Readiness check: `GET http://localhost:4000/health/ready` — it reports whether
PostgreSQL is reachable *and* the schema is applied, so a misconfiguration is
visible before you touch the app.

### 2. Run the Flutter app

```bash
cd frontend
flutter pub get
flutter run
```

The API address is resolved automatically — `10.0.2.2` on an Android emulator,
`localhost` on web and desktop. On a **physical device**, pass your machine's
LAN address:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:4000
```

To demo the UI with no backend at all:

```bash
flutter run --dart-define=DEMO_MODE=true
```

Demo mode is **opt-in on purpose**. A care app must never silently pretend a
sign-in succeeded — without this flag, an unreachable server is reported as an
unreachable server.

### Other backend commands

| Command | What it does |
|---------|--------------|
| `npm run dev` | Start the API with file watching |
| `npm run db:setup` | Create/repair the database and `.env` (idempotent) |
| `npm run db:seed` | Insert the demo accounts + care link (idempotent) |
| `npm run db:reset` | **Destructive.** Drops the database; requires typing `DROP` |

## What's built in this iteration

| Feature | Where |
|---------|-------|
| Role selection at launch (patient / caretaker) | `frontend/lib/views/onboarding/` |
| Sign in & sign up (redesigned, role-aware) | `frontend/lib/views/auth/` |
| Patient dashboard (big buttons, Raha mic, SOS) | `frontend/lib/views/patient/` |
| Caretaker dashboard (alerts, adherence, links) | `frontend/lib/views/caretaker/` |
| Session restore from a stored token | `frontend/lib/controllers/session_controller.dart` |
| Typed API client + error translation | `frontend/lib/core/network/` |
| Two accessibility-driven themes | `frontend/lib/core/theme/` |
| Fixed voice-command safety registry | `frontend/lib/core/constants/voice_commands.dart` |
| Auth API, JWT, RBAC + care-link guards | `backend/src/` |
| Idempotent relational schema | `backend/db/schema.sql` |
| One-command database setup | `backend/scripts/setup-db.js` |

## Roadmap (next iterations)
- Medication CRUD + schedule generation → today's dose list
- Escalation worker (missed-dose sweep) + SOS endpoint
- Care-link invite / accept / revoke flow
- Live speech-to-text wired into the Raha registry
- Safety-gated AI report summarization
- Admin console (RBAC)
