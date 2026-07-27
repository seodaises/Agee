import { CareLinkModel } from '../models/careLinkModel.js';
import { TokenService } from '../services/tokenService.js';
import { ApiError } from '../utils/ApiError.js';
import { asyncHandler } from '../utils/asyncHandler.js';

/**
 * Authentication + RBAC guards.
 *
 * These are the only place `req.user` is ever assigned, so a route is either
 * explicitly protected or explicitly public — there is no third state.
 */

/** Verifies the Bearer token and attaches `{ id, role }` to `req.user`. */
export function requireAuth(req, _res, next) {
  const header = req.headers.authorization ?? '';
  const token = header.startsWith('Bearer ') ? header.slice(7).trim() : null;

  if (!token) throw ApiError.unauthorized('Authentication required.');

  req.user = TokenService.verify(token); // throws 401 when invalid/expired
  next();
}

/**
 * Role guard. Usage: `router.get('/x', requireAuth, requireRole('admin'), h)`.
 * Roles: patient | caretaker | admin.
 */
export function requireRole(...allowed) {
  return (req, _res, next) => {
    if (!req.user || !allowed.includes(req.user.role)) {
      throw ApiError.forbidden();
    }
    next();
  };
}

/**
 * The care-link guard: the rule that a caretaker may only touch data for a
 * patient they are actively linked to. Admins bypass; a patient may always
 * reach their own record.
 *
 * Reads the patient id from `req.params[param]`.
 */
export function requireCareLink(param = 'patientId') {
  return asyncHandler(async (req, _res, next) => {
    const patientId = req.params[param];
    const { id, role } = req.user;

    if (role === 'admin') return next();
    if (role === 'patient') {
      if (id !== patientId) throw ApiError.forbidden();
      return next();
    }
    if (!(await CareLinkModel.isLinked(id, patientId))) throw ApiError.forbidden();
    next();
  });
}
