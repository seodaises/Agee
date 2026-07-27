/**
 * SQL catalogue — operational statements that belong to no domain model.
 *
 * Kept here rather than inline in `config/database.js` so the rule holds
 * without exception: SQL text lives in `src/queries/`, nowhere else.
 */
export const SystemQueries = Object.freeze({
  /**
   * Readiness probe: can we connect, and has the schema been applied?
   * `to_regclass` returns NULL instead of raising when the table is absent,
   * so a missing schema is a value to check rather than an error to catch.
   */
  VERIFY_CONNECTION: `
    SELECT to_regclass('public.users') IS NOT NULL AS has_schema,
           current_database()                      AS database`,
});
