/**
 * VIEW — the presentation layer of this MVC API.
 *
 * A JSON API still has views: they are the response representations. Keeping
 * them here (rather than shaping objects inline in controllers) means the
 * database row shape (`full_name`) and the wire shape (`fullName`) are
 * decoupled, and it is impossible to accidentally serialise `password_hash`
 * because no serialiser ever reads it.
 */

/** A user as the mobile client sees it. */
export function userResource(row) {
  if (!row) return null;
  return {
    id: row.id,
    fullName: row.full_name,
    email: row.email,
    role: row.role,
    phone: row.phone ?? null,
  };
}

/** The payload returned by register + login. */
export function sessionResource(row, token) {
  return { user: userResource(row), token };
}

export function collection(rows, resource) {
  return rows.map(resource);
}
