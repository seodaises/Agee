/**
 * An error that is safe to show the client.
 *
 * Anything thrown that is *not* an ApiError is treated by the error handler as
 * an unexpected fault: logged in full, reported to the client as a generic 500.
 * That split is what stops SQL messages or stack traces leaking out of the API.
 */
export class ApiError extends Error {
  /**
   * @param {number} status HTTP status code
   * @param {string} message client-safe message
   * @param {object} [details] optional field-level details, e.g. { email: '…' }
   */
  constructor(status, message, details) {
    super(message);
    this.name = 'ApiError';
    this.status = status;
    this.details = details;
    Error.captureStackTrace?.(this, ApiError);
  }

  static badRequest(message, details) {
    return new ApiError(400, message, details);
  }

  static unauthorized(message = 'Authentication required.') {
    return new ApiError(401, message);
  }

  static forbidden(message = 'You do not have access to this resource.') {
    return new ApiError(403, message);
  }

  static notFound(message = 'Not found.') {
    return new ApiError(404, message);
  }

  static conflict(message, details) {
    return new ApiError(409, message, details);
  }
}
