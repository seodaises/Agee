import { verifyConnection } from '../config/database.js';
import { asyncHandler } from '../utils/asyncHandler.js';

/**
 * Liveness + readiness.
 *
 * `/health` answers "is the process up?"; `/health/ready` answers "can it
 * actually serve traffic?" — which for this API means the database is
 * reachable *and* the schema has been applied. Splitting the two is what lets
 * the app tell a user "the database is not set up" instead of just 500ing.
 */
export const HealthController = {
  live: (_req, res) => res.json({ status: 'ok', service: 'agee-api' }),

  ready: asyncHandler(async (_req, res) => {
    try {
      const { has_schema: hasSchema, database } = await verifyConnection();
      if (!hasSchema) {
        return res.status(503).json({
          status: 'degraded',
          database,
          message: 'Connected, but the schema is missing. Run: npm run db:setup',
        });
      }
      return res.json({ status: 'ok', database, schema: 'applied' });
    } catch (err) {
      return res.status(503).json({
        status: 'down',
        message: 'Cannot reach PostgreSQL.',
        detail: err.message,
      });
    }
  }),
};
