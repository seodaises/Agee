/// A failed API call, already translated into something worth showing a user.
///
/// [fieldErrors] mirrors the backend's `errors` object (`{ email: "…" }`), which
/// lets a form highlight the offending input instead of only flashing a
/// snackbar — a meaningful difference for an elderly user who may not catch a
/// message that disappears.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, String> fieldErrors;

  const ApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
  });

  /// The backend could not be reached at all (server down, wrong host, no Wi-Fi).
  const ApiException.offline(this.message)
      : statusCode = null,
        fieldErrors = const {};

  bool get isOffline => statusCode == null;
  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => 'ApiException($statusCode): $message';
}
