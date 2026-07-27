import pg from 'pg';
import { env } from './env.js';
import { SystemQueries } from '../queries/systemQueries.js';

/**
 * The single shared PostgreSQL connection pool.
 *
 * Every query in the app goes through {@link query} or {@link transaction},
 * so there is exactly one place to add logging, metrics or retry policy —
 * and no module ever opens its own connection.
 */
export const pool = new pg.Pool({
  connectionString: env.databaseUrl,
  max: 10,
  idleTimeoutMillis: 30_000,
  connectionTimeoutMillis: 5_000,
});

// A pool error (e.g. the DB restarted) must not take the process down silently.
pool.on('error', (err) => console.error('[db] idle client error:', err.message));

/** Run a parameterised query. Never interpolate user input into `text`. */
export function query(text, params) {
  return pool.query(text, params);
}

/**
 * Run `fn` inside a transaction, committing on success and rolling back on any
 * throw. The escalation engine depends on this: a missed dose must produce its
 * alert and every delivery row, or none of them.
 *
 * @param {(client: pg.PoolClient) => Promise<T>} fn
 * @returns {Promise<T>}
 * @template T
 */
export async function transaction(fn) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const result = await fn(client);
    await client.query('COMMIT');
    return result;
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}

/**
 * Boot-time check. Confirms we can connect AND that the schema has been
 * applied, so a misconfigured database is reported once at startup instead of
 * as a 500 on the user's first sign-in attempt.
 */
export async function verifyConnection() {
  const { rows } = await query(SystemQueries.VERIFY_CONNECTION);
  return rows[0];
}

export async function closePool() {
  await pool.end();
}
