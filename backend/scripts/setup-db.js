/**
 * One-command database setup.
 *
 *     npm run db:setup
 *
 * What it does, in order:
 *   1. asks for your PostgreSQL superuser password (never echoed, never stored)
 *   2. creates a dedicated, unprivileged `agee_app` login role with a strong
 *      generated password — the API never runs as superuser
 *   3. creates the `agee` database owned by that role
 *   4. installs the pgcrypto + citext extensions (needs superuser, hence step 1)
 *   5. applies db/schema.sql as `agee_app` (idempotent — safe to re-run)
 *   6. writes .env with a working DATABASE_URL and a fresh random JWT_SECRET
 *
 * Re-running is safe and non-destructive. Use `npm run db:reset` to start over.
 */

import { randomBytes } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import pg from 'pg';

import { BACKEND_ROOT, readEnvFile, writeEnvFile } from './lib/envFile.js';
import { ask, askSecret, closePrompts, log, requireInteractive } from './lib/prompt.js';

const APP_ROLE = 'agee_app';
const APP_DB = 'agee';

/** URL-safe secret. Base64url avoids characters that would break a URI. */
const secret = (bytes) => randomBytes(bytes).toString('base64url');

function connectionString({ host, port, user, password, database }) {
  return `postgresql://${encodeURIComponent(user)}:${encodeURIComponent(password)}@${host}:${port}/${database}`;
}

async function withClient(config, fn) {
  const client = new pg.Client(config);
  await client.connect();
  try {
    return await fn(client);
  } finally {
    await client.end();
  }
}

async function main() {
  requireInteractive('db:setup');

  log.plain('\n==============================================');
  log.plain('  Agee - PostgreSQL setup');
  log.plain('==============================================');
  log.plain('\n  Your superuser password is used only for this session.');
  log.plain('  It is never written to disk and never echoed.\n');

  const host = await ask('  PostgreSQL host', 'localhost');
  const port = await ask('  Port', '5432');
  const superUser = await ask('  Superuser name', 'postgres');
  const superPassword = await askSecret(`  Password for "${superUser}"`);

  if (!superPassword) {
    log.fail('No password entered. Aborting.');
    process.exit(1);
  }

  const admin = { host, port: Number(port), user: superUser, password: superPassword, database: 'postgres' };

  // --- 1. Verify the superuser credentials before changing anything. -------
  log.step('Connecting as superuser...');
  try {
    const version = await withClient(admin, (c) => c.query('SELECT version()'));
    log.ok(version.rows[0].version.split(',')[0]);
  } catch (err) {
    log.fail(explainConnectionError(err, host, port, superUser));
    process.exit(1);
  }

  // --- 2. Application role. Reuse its password if .env already has one, so
  //        re-running setup does not invalidate a working configuration. ----
  const existingEnv = readEnvFile();
  const appPassword = existingAppPassword(existingEnv) ?? secret(24);

  log.step(`Creating the application role "${APP_ROLE}"...`);
  await withClient(admin, async (client) => {
    const { rowCount } = await client.query('SELECT 1 FROM pg_roles WHERE rolname = $1', [APP_ROLE]);
    if (rowCount === 0) {
      // Identifiers cannot be parameterised; APP_ROLE is a hard-coded constant,
      // and the password is passed through the safe literal quoter.
      await client.query(`CREATE ROLE ${APP_ROLE} LOGIN PASSWORD ${quote(appPassword)}`);
      log.ok(`Role "${APP_ROLE}" created (unprivileged, login only).`);
    } else {
      await client.query(`ALTER ROLE ${APP_ROLE} WITH LOGIN PASSWORD ${quote(appPassword)}`);
      log.ok(`Role "${APP_ROLE}" already existed - password synced with .env.`);
    }
  });

  // --- 3. Database, owned by the app role. --------------------------------
  log.step(`Creating the database "${APP_DB}"...`);
  await withClient(admin, async (client) => {
    const { rowCount } = await client.query('SELECT 1 FROM pg_database WHERE datname = $1', [APP_DB]);
    if (rowCount === 0) {
      await client.query(`CREATE DATABASE ${APP_DB} OWNER ${APP_ROLE}`);
      log.ok(`Database "${APP_DB}" created, owned by ${APP_ROLE}.`);
    } else {
      await client.query(`ALTER DATABASE ${APP_DB} OWNER TO ${APP_ROLE}`);
      log.ok(`Database "${APP_DB}" already existed - ownership confirmed.`);
    }
  });

  // --- 4. Extensions need superuser, so they are installed here rather than
  //        in schema.sql (which runs as the unprivileged app role). ---------
  log.step('Installing required extensions...');
  await withClient({ ...admin, database: APP_DB }, async (client) => {
    await client.query('CREATE EXTENSION IF NOT EXISTS pgcrypto'); // gen_random_uuid()
    await client.query('CREATE EXTENSION IF NOT EXISTS citext');   // case-insensitive email
    log.ok('pgcrypto + citext ready.');
  });

  // --- 5. Schema, applied as the app role inside one transaction. ----------
  const appConfig = {
    host,
    port: Number(port),
    user: APP_ROLE,
    password: appPassword,
    database: APP_DB,
  };

  log.step('Applying db/schema.sql...');
  const sql = readFileSync(resolve(BACKEND_ROOT, 'db/schema.sql'), 'utf8');
  await withClient(appConfig, async (client) => {
    // All-or-nothing: a partly applied schema is worse than none at all.
    await client.query('BEGIN');
    try {
      await client.query(sql);
      await client.query('COMMIT');
    } catch (err) {
      await client.query('ROLLBACK');
      throw err;
    }
    const { rows } = await client.query(
      `SELECT count(*)::int AS tables FROM information_schema.tables
        WHERE table_schema = 'public' AND table_type = 'BASE TABLE'`
    );
    log.ok(`Schema applied - ${rows[0].tables} tables present.`);
  });

  // --- 6. Write .env. Keep an existing strong JWT secret so sessions that are
  //        already issued stay valid across a re-run. -----------------------
  log.step('Writing .env...');
  const jwtSecret =
    existingEnv.JWT_SECRET && existingEnv.JWT_SECRET.length >= 32 && !existingEnv.JWT_SECRET.startsWith('change-me')
      ? existingEnv.JWT_SECRET
      : secret(48);

  const hadBackup = writeEnvFile({
    NODE_ENV: existingEnv.NODE_ENV || 'development',
    PORT: existingEnv.PORT || '4000',
    DATABASE_URL: connectionString(appConfig),
    JWT_SECRET: jwtSecret,
    JWT_EXPIRES_IN: existingEnv.JWT_EXPIRES_IN || '7d',
    BCRYPT_ROUNDS: existingEnv.BCRYPT_ROUNDS || '12',
    CORS_ORIGINS: existingEnv.CORS_ORIGINS || '*',
  });

  log.ok('.env written with a working DATABASE_URL and a random JWT_SECRET.');
  if (hadBackup) log.warn('Your previous .env was saved as .env.backup');

  log.plain('\n----------------------------------------------');
  log.plain('  Database is ready.');
  log.plain('\n  Next:');
  log.plain('    npm run db:seed    # demo patient / caretaker / admin accounts');
  log.plain('    npm run dev        # start the API on http://localhost:4000');
  log.plain('----------------------------------------------\n');
}

/** Reuse the app password already embedded in DATABASE_URL, if it is ours. */
function existingAppPassword(envValues) {
  if (!envValues.DATABASE_URL) return null;
  try {
    const url = new URL(envValues.DATABASE_URL);
    if (decodeURIComponent(url.username) !== APP_ROLE) return null;
    const password = decodeURIComponent(url.password);
    return password.length >= 16 ? password : null;
  } catch {
    return null;
  }
}

/** Safely quote a SQL string literal (passwords cannot be parameterised in DDL). */
function quote(value) {
  return `'${value.replaceAll("'", "''")}'`;
}

function explainConnectionError(err, host, port, user) {
  if (err.code === 'ECONNREFUSED') {
    return `Nothing is listening on ${host}:${port}. Is the PostgreSQL service running?`;
  }
  if (err.code === '28P01' || /password authentication failed/i.test(err.message)) {
    return `Wrong password for "${user}". This is the password you set when installing PostgreSQL.`;
  }
  if (err.code === '28000') {
    return `The role "${user}" is not allowed to connect. Try the superuser you created at install time.`;
  }
  return err.message;
}

main()
  .then(closePrompts)
  .catch((err) => {
    log.fail(err.message);
    closePrompts();
    process.exit(1);
  });
