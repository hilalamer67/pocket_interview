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
  if (error is AuthFailure) return ErrorCause(_stripDot(error.message), '');
  if (error is CvException) return ErrorCause(_stripDot(error.message), '');
  if (error is AiUnavailableException) return _aiCause(error.reason);
  if (error is sb.PostgrestException) return _databaseCause(error);
  final network = networkProblemOf(error);
  if (network != null) return networkCause(network);
  if (error is FormatException || error is TypeError) {
    return const ErrorCause(
      'התקבלו מהשרת נתונים לא תקינים',
      'נסו שוב. אם זה חוזר, עדכנו את האפליקציה.',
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

/// The explanation of each network problem.
ErrorCause networkCause(NetworkProblem problem) => switch (problem) {
  NetworkProblem.offline => const ErrorCause(
    'אין חיבור לאינטרנט',
    'בדקו את ה-Wi-Fi או הנתונים הסלולריים ונסו שוב.',
  ),
  NetworkProblem.serverDown => const ErrorCause(
    'השרת לא זמין כרגע',
    'נסו שוב בעוד כמה דקות.',
  ),
  NetworkProblem.connectTimeout => const ErrorCause(
    'החיבור לשרת לקח יותר מדי זמן',
    'בדקו שהחיבור יציב ונסו שוב.',
  ),
  NetworkProblem.interrupted => const ErrorCause(
    'החיבור לשרת נקטע באמצע הפעולה',
    'נסו שוב, רצוי בחיבור יציב יותר.',
  ),
  NetworkProblem.insecure => const ErrorCause(
    'החיבור המאובטח לשרת נכשל (בעיית אבטחה או תעודה)',
    'בדקו שהתאריך והשעה במכשיר נכונים, או נסו רשת אחרת.',
  ),
  NetworkProblem.paused => const ErrorCause(
    'השרת מושהה כי לא היה בו שימוש במשך זמן מה',
    'צריך להפעיל אותו מחדש (Restore) בלוח הבקרה של Supabase.',
  ),
  NetworkProblem.unknownWeb => const ErrorCause(
    'אין חיבור לאינטרנט, או שהשרת לא זמין',
    'בדקו את החיבור ונסו שוב.',
  ),
};

/// The explanation of an HTTP status code from the server. [ai] marks the
/// AI service, where 429 means the free daily quota is used up.
ErrorCause httpStatusCause(int status, {bool ai = false}) {
  final service = ai ? 'שירות ה-AI' : 'השרת';
  final inService = ai ? 'בשירות ה-AI' : 'בשרת';
  return switch (status) {
    400 => ErrorCause(
      '$service לא הבין את הבקשה (400)',
      'נסו שוב. אם זה חוזר, עדכנו את האפליקציה.',
    ),
    401 => const ErrorCause('פג תוקף ההתחברות (401)', 'התנתקו והתחברו מחדש.'),
    403 => const ErrorCause(
      'אין לחשבון הרשאה לפעולה הזו (403)',
      'התנתקו והתחברו מחדש.',
    ),
    404 => ErrorCause(
      '$service לא מצא את מה שביקשנו (404)',
      'ייתכן שהשרת בעדכון. נסו שוב מאוחר יותר.',
    ),
    405 => ErrorCause(
      '$service לא תומך בפעולה הזו (405)',
      'עדכנו את האפליקציה ונסו שוב.',
    ),
    406 || 409 => ErrorCause(
      'הנתונים מתנגשים עם מה שכבר שמור ($status)',
      'רעננו את המסך ונסו שוב.',
    ),
    408 => const ErrorCause(
      'הבקשה לקחה יותר מדי זמן (408)',
      'נסו שוב, רצוי בחיבור יציב יותר.',
    ),
    413 => const ErrorCause(
      'הקובץ או הנתונים גדולים מדי (413)',
      'נסו קובץ קטן יותר.',
    ),
    415 || 422 => ErrorCause(
      '$service לא קיבל את הנתונים שנשלחו ($status)',
      'בדקו את מה שהזנתם ונסו שוב.',
    ),
    429 when ai => const ErrorCause(
      'נגמרה המכסה החינמית של ה-AI להיום (429)',
      'נסו שוב מחר.',
    ),
    429 => const ErrorCause(
      'נשלחו יותר מדי בקשות בזמן קצר (429)',
      'חכו דקה ונסו שוב.',
    ),
    500 => ErrorCause('תקלה פנימית $inService (500)', 'נסו שוב בעוד כמה דקות.'),
    502 => ErrorCause(
      '$service קיבל תשובה שגויה משירות אחר (502)',
      'נסו שוב בעוד כמה דקות.',
    ),
    503 => ErrorCause(
      '$service עמוס או בתחזוקה (503)',
      'נסו שוב בעוד כמה דקות.',
    ),
    504 => ErrorCause(
      '$service לא קיבל תשובה בזמן משירות אחר (504)',
      'נסו שוב בעוד רגע.',
    ),
    540 => networkCause(NetworkProblem.paused),
    >= 500 => ErrorCause('תקלה $inService ($status)', 'נסו שוב בעוד כמה דקות.'),
    >= 400 => ErrorCause('$service דחה את הבקשה ($status)', 'נסו שוב.'),
    _ => ErrorCause('$service החזיר תשובה לא צפויה ($status)', 'נסו שוב.'),
  };
}

ErrorCause _aiCause(String reason) {
  final r = reason.toLowerCase();
  if (r.contains('timeout')) {
    return const ErrorCause('ה-AI לא ענה בזמן', 'נסו שוב בעוד רגע.');
  }
  final status = RegExp(r'status (\d{3})').firstMatch(r);
  if (status != null) {
    return httpStatusCause(int.parse(status.group(1)!), ai: true);
  }
  if (r.contains('unexpected') ||
      r.contains('few') ||
      r.contains('no answer')) {
    return const ErrorCause('ה-AI החזיר תשובה לא תקינה', 'נסו שוב.');
  }
  final network = networkProblemOf(reason);
  if (network != null) return networkCause(network);
  if (r.startsWith('network')) {
    return const ErrorCause(
      'אין חיבור לשירות ה-AI',
      'בדקו את החיבור לאינטרנט ונסו שוב.',
    );
  }
  return const ErrorCause('שירות ה-AI לא זמין כרגע', 'נסו שוב בעוד כמה דקות.');
}

/// PostgREST puts either a Postgres error code (e.g. 42501) or, when the
/// body was not JSON, the HTTP status (e.g. 503) in [code].
ErrorCause _databaseCause(sb.PostgrestException error) {
  final code = error.code ?? '';
  final text = '${error.message} ${error.details ?? ''}'.toLowerCase();
  if (text.contains('paused')) return networkCause(NetworkProblem.paused);
  if (code == 'PGRST301' || code == 'PGRST302' || text.contains('jwt')) {
    return const ErrorCause('פג תוקף ההתחברות', 'התנתקו והתחברו מחדש.');
  }
  if (code == '42501') {
    return const ErrorCause(
      'אין לחשבון הרשאה לפעולה הזו',
      'התנתקו והתחברו מחדש.',
    );
  }
  if (code == '23505') {
    return const ErrorCause('הפריט הזה כבר שמור', 'רעננו את המסך ונסו שוב.');
  }
  if (code == '22P02' || code == '23502' || code == '23514') {
    return const ErrorCause(
      'השרת לא קיבל את הנתונים כי הם לא תקינים',
      'נסו שוב. אם זה חוזר, עדכנו את האפליקציה.',
    );
  }
  if (code == '57014') {
    return const ErrorCause('השרת לא סיים את הפעולה בזמן', 'נסו שוב.');
  }
  if (code == '53300' || code == '53400') {
    return const ErrorCause('השרת עמוס כרגע', 'נסו שוב בעוד כמה דקות.');
  }
  if (code == '42P01' || code == 'PGRST205') {
    return const ErrorCause(
      'הטבלה לא נמצאה בשרת',
      'ייתכן שהשרת בעדכון. נסו שוב מאוחר יותר.',
    );
  }
  final status = int.tryParse(code);
  if (status != null) return httpStatusCause(status);
  if (code.startsWith('PGRST')) {
    return ErrorCause('השרת דחה את הבקשה (קוד $code)', 'נסו שוב.');
  }
  return ErrorCause(
    'תקלה במסד הנתונים${code.isEmpty ? '' : ' (קוד $code)'}',
    'נסו שוב בעוד כמה דקות.',
  );
}

String _stripDot(String text) =>
    text.endsWith('.') ? text.substring(0, text.length - 1) : text;
