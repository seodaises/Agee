import cors from 'cors';
import express from 'express';

import { env } from './config/env.js';
import { HealthController } from './controllers/healthController.js';
import { errorHandler, notFound } from './middleware/errorHandler.js';
import routes from './routes/index.js';

/**
 * Builds the Express application.
 *
 * Deliberately separate from `server.js` (which owns the port and the
 * lifecycle): this module has no side effects, so tests can import the app and
 * make requests against it without ever binding a socket.
 */
export function createApp() {
  const app = express();

  app.disable('x-powered-by');
  app.use(
    cors({
      origin: env.corsOrigins === '*' ? true : env.corsOrigins.split(',').map((o) => o.trim()),
    })
  );
  app.use(express.json({ limit: '1mb' }));

  app.get('/health', HealthController.live);
  app.get('/health/ready', HealthController.ready);

  app.use('/api', routes);

  // Order matters: unmatched route → 404, then the single error funnel.
  app.use(notFound);
  app.use(errorHandler);

  return app;
}
