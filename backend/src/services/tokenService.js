import jwt from 'jsonwebtoken';
import { env } from '../config/env.js';
import { ApiError } from '../utils/ApiError.js';

/**
 * The single place JWTs are minted and verified.
 *
 * The payload deliberately carries only `sub` (user id) and `role` — never the
 * email or name. A token is an identity claim, not a data cache; anything the
 * client needs is fetched fresh so a role change takes effect immediately.
 */
export const TokenService = {
  issue(user) {
    return jwt.sign({ sub: user.id, role: user.role }, env.jwt.secret, {
      expiresIn: env.jwt.expiresIn,
      issuer: 'agee',
    });
  },

  /** @returns {{id: string, role: string}} */
  verify(token) {
    try {
      const payload = jwt.verify(token, env.jwt.secret, { issuer: 'agee' });
      return { id: payload.sub, role: payload.role };
    } catch {
      throw ApiError.unauthorized('Your session has expired. Please sign in again.');
    }
  },
};
