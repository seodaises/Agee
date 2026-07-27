-- ============================================================================
-- Âgée — PostgreSQL schema
-- ----------------------------------------------------------------------------
-- Why PostgreSQL: the domain is relational and safety-critical. Care links are
-- a many-to-many relationship; the escalation engine needs an auditable,
-- transactional event trail (a missed dose must never be silently lost). These
-- invariants are natural to enforce with foreign keys + ACID transactions.
--
-- This file is IDEMPOTENT — running it twice is a no-op, never an error. It is
-- applied by `npm run db:setup`, which creates the required extensions
-- (pgcrypto, citext) first: those need superuser rights, while this script is
-- deliberately run as the unprivileged application role.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- Enum types. CREATE TYPE has no IF NOT EXISTS, so each is guarded.
-- ---------------------------------------------------------------------------
DO $$ BEGIN
    CREATE TYPE user_role AS ENUM ('patient', 'caretaker', 'admin');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
    CREATE TYPE care_link_status AS ENUM ('pending', 'active', 'revoked');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
    CREATE TYPE dose_status AS ENUM ('upcoming', 'taken', 'missed', 'skipped');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
    CREATE TYPE alert_type AS ENUM ('sos', 'missed_dose', 'low_activity');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
    CREATE TYPE alert_severity AS ENUM ('critical', 'high', 'info');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

-- ---------------------------------------------------------------------------
-- RBAC: three roles.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS users (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    full_name     TEXT NOT NULL,
    email         CITEXT UNIQUE NOT NULL,       -- case-insensitive email
    password_hash TEXT NOT NULL,                -- bcrypt hash, never plaintext
    role          user_role NOT NULL DEFAULT 'patient',
    phone         TEXT,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ---------------------------------------------------------------------------
-- Care Link: the relationship that governs which caretaker sees which patient.
-- A patient may have several caretakers and vice-versa → many-to-many.
-- Every RBAC check for patient data ultimately consults this table.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS care_links (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id   UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    caretaker_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    relation     TEXT,                          -- e.g. 'Son', 'Nurse'
    status       care_link_status NOT NULL DEFAULT 'pending',
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_care_link UNIQUE (patient_id, caretaker_id),
    CONSTRAINT chk_distinct CHECK (patient_id <> caretaker_id)
);
CREATE INDEX IF NOT EXISTS idx_care_links_caretaker ON care_links(caretaker_id) WHERE status = 'active';
CREATE INDEX IF NOT EXISTS idx_care_links_patient   ON care_links(patient_id)   WHERE status = 'active';

-- ---------------------------------------------------------------------------
-- Medications & schedules.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS medications (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id   UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    name         TEXT NOT NULL,
    dosage       TEXT NOT NULL,                 -- free text, e.g. '1 tablet (500 mg)'
    instructions TEXT,
    active       BOOLEAN NOT NULL DEFAULT TRUE,
    created_by   UUID REFERENCES users(id),     -- caretaker who added it
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_medications_patient ON medications(patient_id) WHERE active;

-- Recurring times a medication is due (one row per time-of-day slot).
CREATE TABLE IF NOT EXISTS medication_schedules (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    medication_id UUID NOT NULL REFERENCES medications(id) ON DELETE CASCADE,
    time_of_day   TIME NOT NULL,                -- e.g. 08:00
    days_of_week  SMALLINT[] NOT NULL DEFAULT '{0,1,2,3,4,5,6}', -- 0=Sun..6=Sat
    grace_minutes INT NOT NULL DEFAULT 30       -- window before a dose counts as missed
);

-- ---------------------------------------------------------------------------
-- Dose log: the source of truth the escalation engine watches.
-- One row per expected dose occurrence; status transitions are the audit trail.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS dose_logs (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    medication_id UUID NOT NULL REFERENCES medications(id) ON DELETE CASCADE,
    patient_id    UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    scheduled_at  TIMESTAMPTZ NOT NULL,
    status        dose_status NOT NULL DEFAULT 'upcoming',
    logged_at     TIMESTAMPTZ,                  -- when marked taken/skipped
    logged_via    TEXT,                         -- 'tap' | 'voice' | 'auto'
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_dose UNIQUE (medication_id, scheduled_at)
);
CREATE INDEX IF NOT EXISTS idx_dose_logs_due
    ON dose_logs(scheduled_at)
    WHERE status = 'upcoming';                  -- the escalation sweep reads this

-- ---------------------------------------------------------------------------
-- Escalation engine output: alerts routed to caretakers via care_links.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS alerts (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    type           alert_type NOT NULL,
    severity       alert_severity NOT NULL,
    message        TEXT NOT NULL,
    source_dose_id UUID REFERENCES dose_logs(id), -- set for missed_dose alerts
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_alerts_patient ON alerts(patient_id, created_at DESC);

-- Fan-out: an alert is delivered to every active caretaker on the care link.
-- Acknowledgement is tracked per caretaker so we know who responded.
CREATE TABLE IF NOT EXISTS alert_deliveries (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    alert_id        UUID NOT NULL REFERENCES alerts(id) ON DELETE CASCADE,
    caretaker_id    UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    acknowledged_at TIMESTAMPTZ,
    CONSTRAINT uq_delivery UNIQUE (alert_id, caretaker_id)
);
CREATE INDEX IF NOT EXISTS idx_deliveries_open
    ON alert_deliveries(caretaker_id)
    WHERE acknowledged_at IS NULL;

-- ---------------------------------------------------------------------------
-- Voice command audit (Raha) — records the closed-list intent that was matched.
-- Storing only the resolved enum (not free text) reinforces the safety model.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS voice_command_logs (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    matched_intent TEXT,                         -- NULL = unrecognised → rejected
    executed       BOOLEAN NOT NULL DEFAULT FALSE,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ---------------------------------------------------------------------------
-- AI report summaries — safety-gated. We persist the disclaimer that bounded
-- the generation so the safety contract is auditable after the fact.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS report_summaries (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id      UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    uploaded_by     UUID NOT NULL REFERENCES users(id),  -- caretaker
    source_filename TEXT,
    summary_text    TEXT NOT NULL,
    disclaimer      TEXT NOT NULL,               -- "not a diagnosis / consult a professional"
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ---------------------------------------------------------------------------
-- Keep users.updated_at honest in the database, so no application code can
-- forget to maintain it.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION set_updated_at() RETURNS trigger AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_users_updated_at ON users;
CREATE TRIGGER trg_users_updated_at
    BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();
