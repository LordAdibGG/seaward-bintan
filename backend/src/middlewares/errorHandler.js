const { ZodError } = require('zod');
const ApiError = require('../utils/apiError');

function notFoundHandler(req, res, next) {
  next(
    new ApiError(
      404,
      `Endpoint ${req.method} ${req.originalUrl} tidak ditemukan.`,
      'ENDPOINT_NOT_FOUND'
    )
  );
}

function errorHandler(err, req, res, _next) {
  if (err instanceof ZodError) {
    const firstIssue = err.issues[0];
    const fieldPath = firstIssue?.path?.join('.') || 'input';
    return res.status(400).json({
      success: false,
      code: 'VALIDATION_ERROR',
      message: `${firstIssue?.message || 'Data input tidak valid'} (${fieldPath})`,
      errors: err.issues.map((issue) => ({
        field: issue.path.join('.'),
        message: issue.message,
      })),
    });
  }

  if (err instanceof ApiError) {
    return res.status(err.statusCode).json({
      success: false,
      code: err.code,
      message: err.message,
      ...(err.details ? { details: err.details } : {}),
    });
  }

  console.error('[UNHANDLED ERROR]', err);

  return res.status(500).json({
    success: false,
    code: 'INTERNAL_SERVER_ERROR',
    message: 'Terjadi kesalahan internal pada server. Silakan coba lagi nanti.',
  });
}

module.exports = {
  notFoundHandler,
  errorHandler,
};
