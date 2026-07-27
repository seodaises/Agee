import readline from 'node:readline';

/**
 * Tiny interactive-prompt helpers for the setup scripts.
 *
 * Dependency-free on purpose: `npm run db:setup` is the very first thing a new
 * machine runs, so it must not need anything beyond what is already installed.
 *
 * One readline interface is shared by every prompt. Creating a fresh one per
 * question looks tidier but silently swallows buffered input — the script then
 * appears to exit successfully having done nothing, which is the worst possible
 * failure for a setup tool.
 */

let rl = null;

function ui() {
  rl ??= readline.createInterface({ input: process.stdin, output: process.stdout });
  return rl;
}

/** Close the shared interface so the process can exit. */
export function closePrompts() {
  rl?.close();
  rl = null;
}

/**
 * Refuse to run without a terminal.
 *
 * These scripts are interactive by design; piped or redirected stdin would make
 * every prompt return empty and produce a confusing half-configured database.
 */
export function requireInteractive(scriptName) {
  if (process.stdin.isTTY) return;

  console.error(`\n  ${scriptName} must be run in a terminal — it asks for your`);
  console.error('  PostgreSQL password interactively.\n');
  console.error('  Run it directly:\n');
  console.error(`      npm run ${scriptName}\n`);
  process.exit(1);
}

/** Ask a question, returning `fallback` when the user just presses Enter. */
export function ask(question, fallback = '') {
  const suffix = fallback ? ` [${fallback}]` : '';
  return new Promise((resolve) => {
    ui().question(`${question}${suffix}: `, (answer) => resolve(answer.trim() || fallback));
  });
}

/**
 * Ask for a secret without echoing it.
 *
 * The prompt is printed straight to stdout first, then readline's own output is
 * silenced — so neither the typed characters nor their length appear, and the
 * password never reaches the terminal scrollback.
 */
export function askSecret(question) {
  const rli = ui();
  const restore = rli._writeToOutput;

  process.stdout.write(`${question}: `);
  rli._writeToOutput = () => {};

  return new Promise((resolve) => {
    rli.question('', (answer) => {
      rli._writeToOutput = restore;
      process.stdout.write('\n');
      resolve(answer);
    });
  });
}

/** Require the user to type an exact word. Gates destructive actions. */
export async function confirmExact(question, word) {
  const answer = await ask(`${question} (type ${word} to confirm)`);
  return answer === word;
}

/** Plain-ASCII status markers — readable in every Windows terminal. */
export const log = {
  step: (m) => console.log(`\n  ${m}`),
  ok: (m) => console.log(`    [ok]   ${m}`),
  warn: (m) => console.log(`    [warn] ${m}`),
  fail: (m) => console.error(`    [fail] ${m}`),
  plain: (m = '') => console.log(m),
};
