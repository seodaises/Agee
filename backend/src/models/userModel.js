import { query } from '../config/database.js';
import { UserQueries } from '../queries/userQueries.js';

/**
 * MODEL — the data-access surface for a user.
 *
 * Deliberately free of SQL text: the statements live in `queries/userQueries.js`
 * so this file reads as the contract the rest of the app codes against. Nothing
 * outside this module touches the `users` table.
 */
export const UserModel = {
  /**
   * Includes `password_hash` — the only method that does. For login only;
   * every other read path returns a row that cannot leak the hash.
   *
   * @returns {Promise<object|undefined>}
   */
  async findByEmailWithSecret(email) {
    const { rows } = await query(UserQueries.FIND_BY_EMAIL_WITH_SECRET, [email]);
    return rows[0];
  },

  async findById(id) {
    const { rows } = await query(UserQueries.FIND_BY_ID, [id]);
    return rows[0];
  },

  async existsByEmail(email) {
    const { rowCount } = await query(UserQueries.EXISTS_BY_EMAIL, [email]);
    return rowCount > 0;
  },

  /**
   * @param {{fullName: string, email: string, passwordHash: string, role: string, phone?: string}} data
   */
  async create({ fullName, email, passwordHash, role, phone = null }) {
    const { rows } = await query(UserQueries.INSERT, [
      fullName,
      email,
      passwordHash,
      role,
      phone,
    ]);
    return rows[0];
  },

  /**
   * Insert or update by email. Used by the seed script so it stays idempotent.
   *
   * @param {import('pg').PoolClient} [client] run inside an existing transaction
   */
  async upsertByEmail({ fullName, email, passwordHash, role }, client) {
    const run = client ? client.query.bind(client) : query;
    const { rows } = await run(UserQueries.UPSERT_BY_EMAIL, [
      fullName,
      email,
      passwordHash,
      role,
    ]);
    return rows[0];
  },
};
