/**
 * SQL catalogue — `users`.
 *
 * Statements live here, not in the model. The model exposes *what* you can ask
 * for (`findById`, `existsByEmail`); this file holds *how* it is asked. Two
 * things fall out of that separation:
 *
 *  - Reading `userModel.js` tells you the data-access surface at a glance,
 *    without wading through SQL.
 *  - Every statement the application can issue is enumerated in one frozen
 *    object, so the query surface is auditable and nothing can be assembled
 *    ad hoc at a call site.
 *
 * Every statement is parameterised ($1, $2 …). No caller value is ever
 * interpolated into these strings.
 */

/** Columns safe to select for general use — deliberately excludes password_hash. */
const SAFE_COLUMNS = 'id, full_name, email, role, phone, created_at';

export const UserQueries = Object.freeze({
  /** Login only: the one statement permitted to read the password hash. */
  FIND_BY_EMAIL_WITH_SECRET: `
    SELECT ${SAFE_COLUMNS}, password_hash
      FROM users
     WHERE email = $1`,

  FIND_BY_ID: `
    SELECT ${SAFE_COLUMNS}
      FROM users
     WHERE id = $1`,

  EXISTS_BY_EMAIL: `
    SELECT 1
      FROM users
     WHERE email = $1`,

  INSERT: `
    INSERT INTO users (full_name, email, password_hash, role, phone)
         VALUES ($1, $2, $3, $4, $5)
      RETURNING ${SAFE_COLUMNS}`,

  /** Seed/demo use: idempotent upsert so the script can be re-run safely. */
  UPSERT_BY_EMAIL: `
    INSERT INTO users (full_name, email, password_hash, role)
         VALUES ($1, $2, $3, $4)
    ON CONFLICT (email) DO UPDATE
            SET full_name     = EXCLUDED.full_name,
                password_hash = EXCLUDED.password_hash,
                role          = EXCLUDED.role
      RETURNING id, email, role`,
});
