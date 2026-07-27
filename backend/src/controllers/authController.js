import { AuthService } from '../services/authService.js';
import { validateLogin, validateRegister } from '../validators/authValidator.js';
import { asyncHandler } from '../utils/asyncHandler.js';
import { sessionResource, userResource } from '../views/userView.js';

/**
 * CONTROLLER — HTTP only.
 *
 * Each handler does exactly three things: validate the request, ask a service
 * to do the work, and render a view. No SQL, no bcrypt, no JWT logic. That is
 * what keeps the controller readable and the business rules testable.
 */
export const AuthController = {
  /** POST /api/auth/register */
  register: asyncHandler(async (req, res) => {
    const input = validateRegister(req.body);
    const { user, token } = await AuthService.register(input);
    res.status(201).json(sessionResource(user, token));
  }),

  /** POST /api/auth/login */
  login: asyncHandler(async (req, res) => {
    const input = validateLogin(req.body);
    const { user, token } = await AuthService.login(input);
    res.json(sessionResource(user, token));
  }),

  /** GET /api/auth/me — requires a valid Bearer token. */
  me: asyncHandler(async (req, res) => {
    const user = await AuthService.profile(req.user.id);
    res.json({ user: userResource(user) });
  }),
};
