import 'dotenv/config';

/**
 * Environment configuration — loaded and validated once, at boot.
 *
 * Foolproofing rationale: a care app must never start in a half-configured
 * state where, say, JWT_SECRET is missing and tokens are silently unsigned.
 * We validate here and refuse to boot with a message that says exactly what to
 * fix, rather than failing later with a stack trace at request time.
 */

const PLACEHOLDERS = new Set([
  'change-me',
  'change-me-to-a-long-random-string',
  'your-secret-here',
]);

const problems = [];

function read(name, { required = false, fallback = undefined } = {}) {
  const value = process.env[name]?.trim();
  if (value) return value;
  if (required) problems.push(`${name} is missing`);
  return fallback;
}

const nodeEnv = read('NODE_ENV', { fallback: 'development' });
const isProduction = nodeEnv === 'production';

const databaseUrl = read('DATABASE_URL', { required: true });
const jwtSecret = read('JWT_SECRET', { required: true });

if (jwtSecret && PLACEHOLDERS.has(jwtSecret)) {
  problems.push('JWT_SECRET is still the placeholder value');
}
if (jwtSecret && jwtSecret.length < 32) {
  problems.push('JWT_SECRET must be at least 32 characters');
}

if (problems.length > 0) {
  console.error('\n  Âgée backend cannot start — environment is not configured:\n');
  for (const p of problems) console.error(`    ✗ ${p}`);
  console.error('\n  Fix it in one command:\n');
  console.error('      npm run db:setup\n');
  console.error('  (creates the database, applies the schema, and writes a valid .env)\n');
  process.exit(1);
}

export const env = Object.freeze({
  nodeEnv,
  isProduction,
  port: Number(read('PORT', { fallback: '4000' })),
  databaseUrl,
  jwt: Object.freeze({
    secret: jwtSecret,
    expiresIn: read('JWT_EXPIRES_IN', { fallback: '7d' }),
  }),
  /** Comma-separated list, or `*` in development. */
  corsOrigins: read('CORS_ORIGINS', { fallback: '*' }),
  bcryptRounds: Number(read('BCRYPT_ROUNDS', { fallback: '12' })),
});
