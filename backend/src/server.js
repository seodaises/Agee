import { createApp } from './app.js';
import { closePool, verifyConnection } from './config/database.js';
import { env } from './config/env.js';

/**
 * Process entry point: startup checks, listen, graceful shutdown.
 *
 * The database is checked *before* we accept traffic. A care app that is
 * "running" but cannot record a dose is worse than one that refuses to start,
 * so a broken database is reported loudly at boot with the exact fix.
 */

async function checkDatabase() {
  try {
    const { has_schema: hasSchema, database } = await verifyConnection();
    if (!hasSchema) {
      console.warn(`  ⚠  Connected to "${database}" but the schema is missing.`);
      console.warn('     Run:  npm run db:setup\n');
      return;
    }
    console.log(`  ✓ PostgreSQL connected — database "${database}", schema applied.`);
  } catch (err) {
    console.error('\n  ✗ Cannot reach PostgreSQL.');
    console.error(`     ${err.message}`);
    console.error('\n     Fix it with:  npm run db:setup\n');
  }
}

async function start() {
  await checkDatabase();

  const app = createApp();
  const server = app.listen(env.port, () => {
    console.log(`  ✓ Âgée API listening on http://localhost:${env.port}  [${env.nodeEnv}]`);
    console.log(`    health → http://localhost:${env.port}/health/ready\n`);
  });

  // Close in-flight requests and the pool before exiting, so nothing is cut
  // off mid-transaction on a restart.
  for (const signal of ['SIGINT', 'SIGTERM']) {
    process.on(signal, () => {
      console.log(`\n  ${signal} received — shutting down.`);
      server.close(async () => {
        await closePool();
        process.exit(0);
      });
    });
  }
}

start();
