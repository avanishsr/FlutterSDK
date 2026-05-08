class ApiError implements Exception {
  const ApiError({
    required this.code,
    required this.message,
    this.statusCode,
    this.details,
    this.isTransient = false,
  });

  final String code;
  final String message;
  final int? statusCode;
  final Object? details;
  final bool isTransient;

  bool get isUnauthorized =>
      statusCode == 401 || code.toLowerCase() == 'unauthorized';

  @override
  String toString() =>
      'ApiError(code: $code, statusCode: $statusCode, message: $message)';
}
