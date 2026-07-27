import { Router } from 'express';

import authRoutes from './authRoutes.js';

/**
 * The API route table — one file that shows every surface the server exposes.
 *
 * Mounted under /api by the app, so adding a feature is: create the route
 * module, register it here. Nothing else needs to change.
 */
const router = Router();

router.use('/auth', authRoutes);

// Planned for the next iterations — each will be one line here:
//   router.use('/medications', medicationRoutes);  // schedules + today's doses
//   router.use('/doses',       doseRoutes);        // taken/skipped (tap or Raha)
//   router.use('/sos',         sosRoutes);         // escalation trigger
//   router.use('/alerts',      alertRoutes);       // caretaker feed + acknowledge
//   router.use('/care-links',  careLinkRoutes);    // invite / accept / revoke
//   router.use('/reports',     reportRoutes);      // safety-gated AI summaries

export default router;
