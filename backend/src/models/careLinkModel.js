import { query } from '../config/database.js';
import { CareLinkQueries } from '../queries/careLinkQueries.js';

/**
 * MODEL — care links (patient ↔ caretaker, many-to-many).
 *
 * This table is the authority for "may this caretaker see this patient?".
 * Every RBAC decision about patient data goes through {@link isLinked} rather
 * than trusting a claim in the JWT, so revoking a link takes effect at once.
 */
export const CareLinkModel = {
  /** Patients this caretaker is actively linked to. */
  async listPatientsForCaretaker(caretakerId) {
    const { rows } = await query(CareLinkQueries.LIST_PATIENTS_FOR_CARETAKER, [caretakerId]);
    return rows;
  },

  /** Active caretakers for a patient — the fan-out list for escalations. */
  async listCaretakersForPatient(patientId) {
    const { rows } = await query(CareLinkQueries.LIST_CARETAKERS_FOR_PATIENT, [patientId]);
    return rows;
  },

  /** The guard used before serving any patient-scoped resource. */
  async isLinked(caretakerId, patientId) {
    const { rowCount } = await query(CareLinkQueries.IS_LINKED, [caretakerId, patientId]);
    return rowCount > 0;
  },

  /** Insert or reactivate a link. Used by the seed script; idempotent. */
  async upsertActive({ patientId, caretakerId, relation }) {
    await query(CareLinkQueries.UPSERT_ACTIVE, [patientId, caretakerId, relation]);
  },
};
