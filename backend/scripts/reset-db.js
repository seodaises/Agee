/**
 * Destructive: drop and recreate the Âgée database.
 *
 *     npm run db:reset
 *
 * Only for development, when the schema has drifted and a clean slate is
 * quicker than a migration. Requires the superuser password AND the exact word
 * DROP typed at the prompt, so it can never happen by accident or autocomplete.
 */

import pg from 'pg';

import {
  ask,
  askSecret,
  closePrompts,
  confirmExact,
  log,
  requireInteractive,
} from './lib/prompt.js';

const APP_DB = 'agee';

async function main() {
  requireInteractive('db:reset');

  log.plain('\n==============================================');
  log.plain('  Agee - DROP DATABASE');
  log.plain('==============================================');
  log.warn(`This permanently deletes every row in "${APP_DB}".`);

  const confirmed = await confirmExact('\n  Continue?', 'DROP');
  if (!confirmed) {
    log.plain('\n  Cancelled. Nothing was changed.\n');
    return;
  }

  const host = await ask('  PostgreSQL host', 'localhost');
  const port = await ask('  Port', '5432');
  const superUser = await ask('  Superuser name', 'postgres');
  const superPassword = await askSecret(`  Password for "${superUser}"`);

  const client = new pg.Client({
    host,
    port: Number(port),
    user: superUser,
    password: superPassword,
    database: 'postgres',
  });

  await client.connect();
  try {
    // Terminate stray sessions (a running dev server holds a pool open),
    // otherwise DROP DATABASE fails with "database is being accessed".
    await client.query(
      `SELECT pg_terminate_backend(pid) FROM pg_stat_activity
        WHERE datname = $1 AND pid <> pg_backend_pid()`,
      [APP_DB]
    );
    await client.query(`DROP DATABASE IF EXISTS ${APP_DB}`);
    log.ok(`Database "${APP_DB}" dropped.`);
  } finally {
    await client.end();
  }

  log.plain('\n  Now run:  npm run db:setup && npm run db:seed\n');
}

main()
  .then(closePrompts)
  .catch((err) => {
    log.fail(err.message);
    closePrompts();
    process.exit(1);
  });
