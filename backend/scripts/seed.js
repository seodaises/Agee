/**
 * Seed demo accounts + an active care link.
 *
 *     npm run db:seed
 *
 * Idempotent: upserts by email, so running it repeatedly always leaves the
 * database in the same known state. Safe to run before every demo or viva.
 */

import bcrypt from 'bcryptjs';

import { closePool, transaction, verifyConnection } from '../src/config/database.js';
import { env } from '../src/config/env.js';
import { CareLinkModel } from '../src/models/careLinkModel.js';
import { UserModel } from '../src/models/userModel.js';
import { log } from './lib/prompt.js';

/** One shared password across the demo accounts keeps a live demo simple. */
const PASSWORD = 'Agee1234';

const USERS = [
  { fullName: 'Amina Yusuf',  email: 'patient@agee.test',   role: 'patient'   },
  { fullName: 'Sara Khan',    email: 'caretaker@agee.test', role: 'caretaker' },
  { fullName: 'System Admin', email: 'admin@agee.test',     role: 'admin'     },
];

async function seed() {
  const { has_schema: hasSchema } = await verifyConnection();
  if (!hasSchema) {
    log.fail('The schema is not applied yet. Run: npm run db:setup');
    process.exit(1);
  }

  // Same cost factor as the live auth service, so seeded accounts behave
  // identically to registered ones.
  const hash = await bcrypt.hash(PASSWORD, env.bcryptRounds);

  log.step('Seeding demo accounts...');
  // All three users land together or not at all, so a failure part-way through
  // can never leave a half-populated demo.
  const ids = await transaction(async (client) => {
    const created = {};
    for (const user of USERS) {
      const row = await UserModel.upsertByEmail(
        { ...user, passwordHash: hash },
        client
      );
      created[row.email.toLowerCase()] = row.id;
      log.ok(`${row.email.padEnd(22)} (${row.role})`);
    }
    return created;
  });

  // Active care link: caretaker Sara -> patient Amina.
  await CareLinkModel.upsertActive({
    patientId: ids['patient@agee.test'],
    caretakerId: ids['caretaker@agee.test'],
    relation: 'Daughter',
  });
  log.ok('care link: caretaker@agee.test -> patient@agee.test (active)');

  log.plain(`\n  Sign in with any of the above. Password: ${PASSWORD}\n`);
}

seed()
  .then(closePool)
  .catch(async (err) => {
    log.fail(`Seed failed: ${err.message}`);
    await closePool();
    process.exit(1);
  });
