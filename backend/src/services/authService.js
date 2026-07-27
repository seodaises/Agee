import bcrypt from 'bcryptjs';

import { env } from '../config/env.js';
import { UserModel } from '../models/userModel.js';
import { ApiError } from '../utils/ApiError.js';
import { TokenService } from './tokenService.js';

/**
 * SERVICE — the business rules of authentication.
 *
 * Controllers handle HTTP; models handle SQL; the policy that sits between
 * them lives here. Keeping it framework-free means these rules can be unit
 * tested without an Express request, and reused later by the voice layer.
 */

/** Roles a client may self-register as. `admin` is provisioned server-side only. */
const SELF_SERVICE_ROLES = new Set(['patient', 'caretaker']);

export const AuthService = {
  async register({ fullName, email, password, role }) {
    // Defence in depth: even if the validator were bypassed, an `admin` body
    // value can never escalate — it silently degrades to `patient`.
    const safeRole = SELF_SERVICE_ROLES.has(role) ? role : 'patient';

    if (await UserModel.existsByEmail(email)) {
      throw ApiError.conflict('An account with this email already exists.', {
        email: 'This email is already registered.',
      });
    }

    const passwordHash = await bcrypt.hash(password, env.bcryptRounds);
    const user = await UserModel.create({ fullName, email, passwordHash, role: safeRole });

    return { user, token: TokenService.issue(user) };
  },

  async login({ email, password }) {
    const user = await UserModel.findByEmailWithSecret(email);

    // Compare against a dummy hash when the user is missing so the response
    // time does not reveal whether an email is registered (timing oracle).
    const hash = user?.password_hash ?? DUMMY_HASH;
    const passwordMatches = await bcrypt.compare(password, hash);

    if (!user || !passwordMatches) {
      // One generic message for both cases — never confirm an email exists.
      throw ApiError.unauthorized('Invalid email or password.');
    }

    delete user.password_hash;
    return { user, token: TokenService.issue(user) };
  },

  async profile(userId) {
    const user = await UserModel.findById(userId);
    if (!user) throw ApiError.notFound('User not found.');
    return user;
  },
};

/**
 * A genuine cost-12 bcrypt hash of a value nobody can supply. It must be a
 * *valid* hash so bcrypt does the full work factor before returning false —
 * that equal work is the whole point of comparing against it.
 */
const DUMMY_HASH = '$2a$12$2j8Dubom7eyMPKz70IBJmu6Vtg9h3Z3Sl.bYE7GkcB/8g1Dqg64X2';
