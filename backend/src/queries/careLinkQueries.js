/**
 * SQL catalogue — `care_links` (patient ↔ caretaker, many-to-many).
 *
 * This table is the authority for "may this caretaker see this patient?", so
 * having every statement that touches it listed in one place matters: the
 * access rules can be reviewed by reading a single file.
 */
export const CareLinkQueries = Object.freeze({
  LIST_PATIENTS_FOR_CARETAKER: `
    SELECT u.id, u.full_name, u.email, cl.relation, cl.status
      FROM care_links cl
      JOIN users u ON u.id = cl.patient_id
     WHERE cl.caretaker_id = $1 AND cl.status = 'active'
     ORDER BY u.full_name`,

  /** The fan-out list an escalation is delivered to. */
  LIST_CARETAKERS_FOR_PATIENT: `
    SELECT u.id, u.full_name, u.email, cl.relation
      FROM care_links cl
      JOIN users u ON u.id = cl.caretaker_id
     WHERE cl.patient_id = $1 AND cl.status = 'active'`,

  /** The guard consulted before serving any patient-scoped resource. */
  IS_LINKED: `
    SELECT 1
      FROM care_links
     WHERE caretaker_id = $1 AND patient_id = $2 AND status = 'active'`,

  /** Seed/demo use: idempotent so the script can be re-run safely. */
  UPSERT_ACTIVE: `
    INSERT INTO care_links (patient_id, caretaker_id, relation, status)
         VALUES ($1, $2, $3, 'active')
    ON CONFLICT (patient_id, caretaker_id) DO UPDATE
            SET status = 'active', relation = EXCLUDED.relation`,
});
