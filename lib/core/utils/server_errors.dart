import 'dart:async';

/// How long any request to the server may take before we give up, so the
/// app never waits forever on a spinner.
const Duration serverTimeout = Duration(seconds: 15);

/// Shown when the server did not answer in time.
const String timeoutMessage = 'השרת לא עונה כרגע. נסו שוב בעוד רגע.';

/// Shown when there is no connection to the server.
const String noConnectionMessage =
    'אין חיבור לאינטרנט. בדקו את החיבור ונסו שוב.';

/// Turns any error into a short Hebrew message the user can act on.
///
/// [fallback] is used when the error is not about time or connection,
/// e.g. "המחיקה לא הצליחה. נסו שוב.".
String friendlyErrorMessage(Object error, {required String fallback}) {
  if (error is TimeoutException) return timeoutMessage;
  if (isConnectionError(error)) return noConnectionMessage;
  return fallback;
}

/// True when [error] means the server could not be reached at all.
bool isConnectionError(Object error) {
  final text = error.toString();
  return text.contains('SocketException') ||
      text.contains('ClientException') ||
      text.contains('Failed to fetch') ||
      text.contains('XMLHttpRequest') ||
      text.contains('Connection refused') ||
      text.contains('Failed host lookup') ||
      text.contains('AuthRetryableFetchException');
}
