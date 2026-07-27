import { ApiError } from '../utils/ApiError.js';

/**
 * Request validation for the auth routes.
 *
 * Written by hand rather than pulled from a library so the rules are explicit
 * and dependency-free. Each validator returns a *clean* object — controllers
 * receive only trimmed, known fields, so no unexpected key from the request
 * body can ever reach a model.
 */

const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const MIN_PASSWORD = 8;

function collect(rules) {
  const errors = {};
  for (const [field, message] of Object.entries(rules)) {
    if (message) errors[field] = message;
  }
  return errors;
}

function assertValid(errors) {
  if (Object.keys(errors).length > 0) {
    throw ApiError.badRequest('Please check the highlighted fields.', errors);
  }
}

const asText = (value) => (typeof value === 'string' ? value.trim() : '');

export function validateRegister(body = {}) {
  const fullName = asText(body.fullName);
  const email = asText(body.email).toLowerCase();
  const password = typeof body.password === 'string' ? body.password : '';
  const role = asText(body.role) || 'patient';

  assertValid(
    collect({
      fullName:
        fullName.length < 2 ? 'Please enter your full name.'
        : fullName.length > 120 ? 'That name is too long.'
        : null,
      email:
        !EMAIL_PATTERN.test(email) ? 'Please enter a valid email address.'
        : email.length > 254 ? 'That email is too long.'
        : null,
      password:
        password.length < MIN_PASSWORD
          ? `Password must be at least ${MIN_PASSWORD} characters.`
          : password.length > 128 ? 'Password must be under 128 characters.'
          : null,
      role: !['patient', 'caretaker'].includes(role)
        ? 'Choose either patient or caretaker.'
        : null,
    })
  );

  return { fullName, email, password, role };
}

export function validateLogin(body = {}) {
  const email = asText(body.email).toLowerCase();
  const password = typeof body.password === 'string' ? body.password : '';

  assertValid(
    collect({
      email: !EMAIL_PATTERN.test(email) ? 'Please enter a valid email address.' : null,
      password: password.length === 0 ? 'Please enter your password.' : null,
    })
  );

  return { email, password };
}
