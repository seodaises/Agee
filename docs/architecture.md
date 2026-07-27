# Âgée — Architecture & Design Rationale

This document is written to be **defendable in a viva**: every choice is tied to
a reason grounded in the problem (care for the elderly) rather than fashion.

## 1. Stack

| Layer     | Choice                     | Why (defence line) |
|-----------|----------------------------|--------------------|
| Mobile    | Flutter + Dart             | One codebase → iOS + Android; precise control over accessibility (font scale, touch targets), which is essential for an elderly audience. |
| Backend   | Node.js + Express          | Lightweight, fast to iterate, huge ecosystem; JSON-native for a mobile client. |
| Database  | **PostgreSQL**             | The domain is relational and safety-critical (see §3). |
| Auth      | JWT + bcrypt               | Stateless tokens suit a mobile client; bcrypt hashes are industry standard. |
| State (UI)| Provider (`ChangeNotifier`)| Minimal, transparent, easy to explain — no magic. |

## 1b. Why MVC on both sides

The repository is split into two independent applications — `frontend/` (Flutter)
and `backend/` (Express) — with an HTTP contract as the only coupling. Each is
organised as MVC, so the same three questions have the same three answers on
either side.

| Layer | Frontend | Backend | Rule it enforces |
|-------|----------|---------|------------------|
| **Model** | `lib/models/` | `src/models/` | A backend model is a named data-access API with no SQL text in it. Swapping the storage engine touches only the model and its query file. |
| **Queries** | — | `src/queries/` | Every SQL statement the application can issue, as frozen constants. Nothing is assembled ad hoc at a call site, so the whole query surface is reviewable in one directory. |
| **View** | `lib/views/` (screens) | `src/views/` (JSON serialisers) | The backend serialisers never read `password_hash`, so it cannot leak — not by omission, but by construction. |
| **Controller** | `lib/controllers/` | `src/controllers/` | Backend controllers do three things only: validate, call a service, render a view. No SQL, no bcrypt, no JWT. |

Supporting layers sit beside them rather than inside them:

- `services/` — business rules, framework-free, so they can be unit tested with
  no HTTP request and reused later by the voice layer.
- `validators/` — request validation that returns a *clean* object, so no
  unexpected key from a request body can reach a model.
- `middleware/` — the auth/RBAC guards and a single error funnel.
- `config/` — environment validation and the connection pool.

> Defence: *"Both halves use MVC, so any change has one obvious home. The
> strongest example is that SQL exists in exactly one directory — the models
> expose named methods, not statements — and the response serialisers never
> touch the password hash. The layering isn't decoration; it removes whole
> classes of mistake."*

Only one statement in the whole catalogue reads `password_hash`, and it is
named `FIND_BY_EMAIL_WITH_SECRET` so its single legitimate use (login) is
obvious on sight. Every other read path selects an explicit column list that
excludes it — the hash cannot leak through a `SELECT *` that nobody wrote.

### Two decisions that follow from the layering

**`app.js` is separate from `server.js`.** `app.js` builds the Express
application and has no side effects; `server.js` owns the port, the startup
database check and graceful shutdown. Tests can import the app and make requests
without binding a socket.

**Configuration fails fast.** `config/env.js` validates the environment at boot
and refuses to start on a missing or placeholder `JWT_SECRET`. A care app that is
"running" but cannot record a dose is worse than one that refuses to start, so
`server.js` also verifies the database *and its schema* before accepting traffic,
and `/health/ready` reports both.

## 2. Why PostgreSQL over MongoDB

The features push hard toward a relational model:

- **Care Link** is a many-to-many relationship (patient ↔ caretaker) with its
  own status lifecycle → a join table with foreign keys.
- **Escalation engine** is safety-critical. A missed dose or SOS *must not* be
  lost or double-processed. Postgres gives **ACID transactions** and referential
  integrity; a document store would make those invariants the application's
  problem instead of the database's.
- **RBAC**, dose schedules and the **dose-log audit trail** are all naturally
  normalized tables.

> Defence: *"I chose PostgreSQL because the escalation engine is safety-critical
> and needs ACID guarantees plus referential integrity across care-link
> relationships. MongoDB would push those invariants into application code and
> weaken them."*

## 3. The Escalation Engine (protected core)

Inputs → Engine → Output, all auditable in the schema:

```
dose_logs (status=upcoming, past due + grace)   ┐
SOS trigger (patient action / Raha voice)       ├─▶  create alerts row
                                                ┘        │
                                                         ▼
                                        fan-out to every ACTIVE care_link
                                                         │
                                                         ▼
                                     alert_deliveries (one per caretaker)
                                                         │
                                          caretaker acknowledges → timestamp
```

- A scheduled sweep (cron/worker) flips overdue `upcoming` doses to `missed`
  **inside a transaction** and inserts the `alerts` + `alert_deliveries` rows.
- SOS is the same pipeline with `type='sos', severity='critical'` and immediate
  delivery.
- Because delivery is a **separate row per caretaker**, we can prove who was
  notified and who responded — important for a care product.

## 4. Raha voice layer — the hard safety rule

`frontend/lib/core/constants/voice_commands.dart` holds a **closed registry**.

- Speech → transcript → `VoiceCommandRegistry.resolve()` → **either** a member of
  the `VoiceIntent` enum **or** `null`.
- `null` never triggers an action — Raha re-prompts. The AI/keyword layer may
  only *classify into* the enum; it can never *invent* a new action.
- **Code-switching**: each command's keyword set includes English, Roman-Urdu,
  and Urdu-script forms, so mixed speech resolves to the same intent.
- `voice_command_logs` stores only the matched enum (or NULL), making the
  closed-list guarantee auditable.

## 5. Safety-gated AI report summarization

- Caretaker uploads a medical report → the AI produces a **plain-language,
  non-alarming** summary for the patient.
- Hard bounds (enforced in the prompt contract and persisted as `disclaimer` on
  every `report_summaries` row): **no diagnosis, no dosage advice, always defer
  to a professional.**

## 6. RBAC

Three roles: `patient`, `caretaker`, `admin`.

- Enforced server-side by `requireAuth` + `requireRole(...)` middleware.
- Admin is **never** a self-service signup — provisioned server-side. The mobile
  role picker only offers patient/caretaker.
- All access to a patient's data is ultimately gated by an **active `care_link`**.

## 7. Two design languages (the UI defence)

| | Patient (elderly) | Caretaker |
|-|-------------------|-----------|
| Base body text | 20sp | 14–15sp |
| Min touch target | **72dp** | 48dp |
| Actions per screen | ≤ 3 | many (scannable) |
| Palette | warm, high-contrast, low-glare | modern neutral Material 3 |
| Signature elements | big Raha mic, always-visible SOS | alerts feed, adherence stats |

Both themes share one brand palette (`frontend/lib/core/theme/app_palette.dart`) but express it through
`patient_theme.dart` and `caretaker_theme.dart`. The **same auth screens** render
correctly for both audiences purely by swapping the ambient `ThemeData` — no
duplicated screen code.
