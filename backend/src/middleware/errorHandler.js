import { env } from '../config/env.js';
import { ApiError } from '../utils/ApiError.js';

/** 404 for any route that fell through the router. */
export function notFound(req, _res, next) {
  next(ApiError.notFound(`No route matches ${req.method} ${req.originalUrl}`));
}

/**
 * The single error funnel for the whole API.
 *
 * Known (`ApiError`) failures are reported as written. Everything else is an
 * unexpected fault: logged with its stack for us, reduced to a generic 500 for
 * the client, so internal details never leak. Postgres error codes are mapped
 * here because that translation is a transport concern, not a model one.
 */
// eslint-disable-next-line no-unused-vars -- Express identifies handlers by arity (4).
export function errorHandler(err, req, res, _next) {
  const mapped = mapKnownDatabaseErrors(err);

  if (mapped instanceof ApiError) {
    return res.status(mapped.status).json({
      message: mapped.message,
      ...(mapped.details ? { errors: mapped.details } : {}),
    });
  }

  console.error(`[error] ${req.method} ${req.originalUrl}`, err);

  return res.status(500).json({
    message: 'Something went wrong on our side. Please try again.',
    ...(env.isProduction ? {} : { debug: err.message }),
  });
}

function mapKnownDatabaseErrors(err) {
  if (err instanceof ApiError) return err;

  switch (err?.code) {
    case '23505': // unique_violation
      return ApiError.conflict('That record already exists.');
    case '23503': // foreign_key_violation
      return ApiError.badRequest('A referenced record does not exist.');

    // Setup was never completed: no schema, no database, or wrong credentials.
    // These are configuration faults, not server faults — say so, and say the
    // fix, rather than hiding them behind a generic 500.
    case '42P01': // undefined_table
    case '3D000': // invalid_catalog_name (database does not exist)
    case '28P01': // invalid_password
    case '28000': // invalid_authorization_specification
      return new ApiError(503, 'The database is not set up yet. Run: npm run db:setup');

    case 'ECONNREFUSED':
    case 'ENOTFOUND':
    case '57P03': // cannot_connect_now
      return new ApiError(503, 'The database is unavailable. Please try again shortly.');

    default:
      return err;
  }
}
