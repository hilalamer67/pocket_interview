import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../core/utils/server_errors.dart';
import 'ai_client.dart';
import 'auth_service.dart';
import 'cv_service.dart';

/// Why something failed, in words the user understands, with what to do
/// about it.
class ErrorCause {
  const ErrorCause(this.cause, this.advice);

  /// What went wrong, e.g. "אין חיבור לאינטרנט".
  final String cause;

  /// What the user can do, e.g. "בדקו את החיבור ונסו שוב.".
  final String advice;
}

/// Finds the cause of [error]. Every screen uses this, so the same problem
/// is always explained the same way.
ErrorCause errorCause(Object error) {
  if (error is TimeoutException) {
    return const ErrorCause('השרת לא ענה בזמן', 'נסו שוב בעוד רגע.');
  }
  if (error is AuthFailure) {
    return ErrorCause(_stripDot(error.message), '');
  }
  if (error is CvException) {
    return ErrorCause(_stripDot(error.message), '');
  }
  if (error is AiUnavailableException) return _aiCause(error.reason);
  if (error is sb.PostgrestException) return _databaseCause(error);
  if (isConnectionError(error)) {
    return const ErrorCause(
      'אין חיבור לאינטרנט, או שהשרת לא זמין',
      'בדקו את החיבור ונסו שוב.',
    );
  }
  if (error is FormatException || error is TypeError) {
    return const ErrorCause(
      'התקבלו מהשרת נתונים לא תקינים',
      'נסו שוב. אם זה חוזר, דווחו לנו.',
    );
  }
  return const ErrorCause('קרתה תקלה לא צפויה', 'נסו שוב.');
}

/// "[action]: [cause]. [advice]", e.g.
/// "המחיקה לא הצליחה: אין חיבור לאינטרנט. בדקו את החיבור ונסו שוב."
String explainError(Object error, {required String action}) {
  final c = errorCause(error);
  return ['$action: ${c.cause}.', if (c.advice.isNotEmpty) c.advice].join(' ');
}

ErrorCause _aiCause(String reason) {
  final r = reason.toLowerCase();
  if (r.contains('timeout')) {
    return const ErrorCause('ה-AI לא ענה בזמן', 'נסו שוב בעוד רגע.');
  }
  if (r.contains('429')) {
    return const ErrorCause(
      'נגמרה המכסה החינמית של ה-AI להיום',
      'נסו שוב מחר.',
    );
  }
  if (r.contains('401') || r.contains('403')) {
    return const ErrorCause('פג תוקף ההתחברות', 'התנתקו והתחברו מחדש.');
  }
  if (RegExp(r'status 5\d\d').hasMatch(r)) {
    return const ErrorCause('שרת ה-AI עמוס או בתקלה', 'נסו שוב בעוד כמה דקות.');
  }
  if (r.contains('unexpected') ||
      r.contains('few') ||
      r.contains('no answer')) {
    return const ErrorCause('ה-AI החזיר תשובה לא תקינה', 'נסו שוב.');
  }
  if (isConnectionError(reason)) {
    return const ErrorCause(
      'אין חיבור לאינטרנט, או שהשרת לא זמין',
      'בדקו את החיבור ונסו שוב.',
    );
  }
  return const ErrorCause('שרת ה-AI לא זמין כרגע', 'נסו שוב בעוד כמה דקות.');
}

ErrorCause _databaseCause(sb.PostgrestException error) {
  final code = error.code ?? '';
  final message = error.message.toLowerCase();
  if (code == 'PGRST301' || code == '401' || message.contains('jwt')) {
    return const ErrorCause('פג תוקף ההתחברות', 'התנתקו והתחברו מחדש.');
  }
  if (code == '42501' || code == '403') {
    return const ErrorCause(
      'אין לחשבון הרשאה לפעולה הזו',
      'התנתקו והתחברו מחדש.',
    );
  }
  if (code.startsWith('5') || code.startsWith('PGRST0')) {
    return const ErrorCause('תקלה בשרת', 'נסו שוב בעוד כמה דקות.');
  }
  return ErrorCause(
    'השרת דחה את הבקשה${code.isEmpty ? '' : ' (קוד $code)'}',
    'נסו שוב.',
  );
}

String _stripDot(String text) =>
    text.endsWith('.') ? text.substring(0, text.length - 1) : text;
