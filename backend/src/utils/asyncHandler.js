/**
 * Wraps an async route handler so a rejected promise reaches Express's error
 * middleware instead of becoming an unhandled rejection.
 *
 * Express 4 does not await handlers, so without this every controller would
 * need its own try/catch. With it, controllers stay linear and every failure
 * funnels through one error handler.
 */
export const asyncHandler = (fn) => (req, res, next) =>
  Promise.resolve(fn(req, res, next)).catch(next);
