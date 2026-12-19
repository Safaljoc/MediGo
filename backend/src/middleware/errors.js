import { ZodError } from 'zod';

export function fail(status, message) {
  throw Object.assign(new Error(message), { status });
}

export function reportError(error, req, res, next) {
  if (res.headersSent) return next(error);
  if (error instanceof ZodError) {
    return res.status(400).json({
      error: 'Please check the supplied information',
      details: error.issues.map((issue) => ({
        field: issue.path.join('.'),
        message: issue.message,
      })),
    });
  }
  if (error.code === 11000) {
    const message = error.keyPattern?.email
      ? 'This email is already registered. Please log in.'
      : 'An active assignment already exists.';
    return res.status(409).json({ error: message });
  }
  if (error.status >= 400 && error.status < 500) {
    return res.status(error.status).json({ error: error.message });
  }
  console.error('API failure:', error.name);
  return res.status(500).json({ error: 'Server error. Please try again.' });
}
