import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_interview/core/utils/server_errors.dart';
import 'package:pocket_interview/services/ai_client.dart';
import 'package:pocket_interview/services/auth_service.dart';
import 'package:pocket_interview/services/cv_service.dart';
import 'package:pocket_interview/services/error_messages.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

void main() {
  const action = 'המחיקה לא הצליחה';

  group('every message says what failed and why', () {
    test('timeout', () {
      expect(
        explainError(TimeoutException('slow'), action: action),
        'המחיקה לא הצליחה: השרת לא ענה בזמן. נסו שוב בעוד רגע.',
      );
    });

    test('no connection', () {
      for (final error in [
        Exception('ClientException: Failed to fetch'),
        Exception('Failed host lookup: example.com'),
      ]) {
        expect(
          explainError(error, action: action),
          contains('אין חיבור לאינטרנט'),
          reason: '$error',
        );
      }
    });

    test('database: expired sign-in, no permission, server fault', () {
      expect(
        errorCause(
          const sb.PostgrestException(message: 'JWT expired', code: 'PGRST301'),
        ).cause,
        'פג תוקף ההתחברות',
      );
      expect(
        errorCause(
          const sb.PostgrestException(message: 'denied', code: '42501'),
        ).cause,
        contains('הרשאה'),
      );
      expect(
        errorCause(const sb.PostgrestException(message: 'boom', code: '500'))
            .cause,
        'תקלה פנימית בשרת (500)',
      );
    });

    test('AI: timeout, quota, signed out, busy, bad reply', () {
      String cause(String reason) =>
          errorCause(AiUnavailableException(reason)).cause;
      expect(cause('timeout'), 'ה-AI לא ענה בזמן');
      expect(cause('status 429'), contains('המכסה'));
      expect(cause('status 401'), contains('פג תוקף ההתחברות'));
      expect(cause('status 503'), contains('עמוס'));
      expect(cause('unexpected reply'), contains('לא תקינה'));
    });

    test('AI on Android without internet names the cause', () {
      String cause(String reason) =>
          errorCause(AiUnavailableException(reason)).cause;
      // What Supabase reports on Android when DNS fails (status 0).
      expect(
        cause(
          "network: ClientException with SocketException: Failed host "
          "lookup: 'x.supabase.co' (OS Error: No address associated with "
          'hostname, errno = 7) ',
        ),
        'אין חיבור לאינטרנט',
      );
      expect(cause('network: something else '), 'אין חיבור לשירות ה-AI');
    });

    test('bad data from the server', () {
      expect(
        errorCause(const FormatException('x')).cause,
        contains('לא תקינים'),
      );
    });

    test('anything else still says it was unexpected', () {
      expect(
        explainError(StateError('boom'), action: action),
        'המחיקה לא הצליחה: קרתה תקלה לא צפויה. נסו שוב.',
      );
    });
  });

  test('sign-in errors keep their own reason, with the code if unknown', () {
    expect(const AuthFailure(AuthFailureKind.timeout).message, timeoutMessage);
    expect(
      const AuthFailure(AuthFailureKind.other, code: '500').message,
      contains('(500)'),
    );
    expect(
      AuthFailure(
        AuthFailureKind.network,
        source: Exception('HandshakeException: CERTIFICATE_VERIFY_FAILED'),
      ).message,
      contains('החיבור המאובטח'),
    );
  });

  group('network problems each get their own explanation', () {
    final cases = <String, String>{
      'SocketException: Failed host lookup: x.supabase.co':
          'אין חיבור לאינטרנט',
      'SocketException: Network is unreachable': 'אין חיבור לאינטרנט',
      'SocketException: Connection refused': 'השרת לא זמין',
      'SocketException: Connection timed out': 'לקח יותר מדי זמן',
      'HttpException: Connection reset by peer': 'נקטע באמצע',
      'Connection closed before full header was received': 'נקטע באמצע',
      'HandshakeException: CERTIFICATE_VERIFY_FAILED': 'החיבור המאובטח',
      'ClientException: Failed to fetch': 'אין חיבור לאינטרנט, או שהשרת',
      'Project paused': 'מושהה',
    };
    cases.forEach((text, expected) {
      test(text, () {
        expect(errorCause(Exception(text)).cause, contains(expected));
      });
    });
  });

  group('every HTTP status code is explained', () {
    final cases = <int, String>{
      400: 'לא הבין',
      401: 'פג תוקף',
      403: 'הרשאה',
      404: 'לא מצא',
      405: 'לא תומך',
      408: 'יותר מדי זמן',
      409: 'מתנגשים',
      413: 'גדולים מדי',
      422: 'לא קיבל',
      429: 'יותר מדי בקשות',
      500: 'תקלה פנימית',
      502: 'תשובה שגויה',
      503: 'עמוס',
      504: 'לא קיבל תשובה בזמן',
      540: 'מושהה',
      418: 'דחה',
      599: 'תקלה',
    };
    cases.forEach((status, expected) {
      test('$status', () {
        final c = httpStatusCause(status);
        expect(c.cause, contains(expected));
        expect(c.advice, isNotEmpty);
      });
    });

    test('429 from the AI means the daily quota', () {
      expect(httpStatusCause(429, ai: true).cause, contains('המכסה'));
    });

    test('a database error with an HTTP status uses it', () {
      expect(
        errorCause(const sb.PostgrestException(message: '', code: '503')).cause,
        contains('עמוס'),
      );
      expect(
        errorCause(
          const sb.PostgrestException(message: 'Project paused', code: '540'),
        ).cause,
        contains('מושהה'),
      );
    });
  });

  test('a CV that could not be read says why', () {
    final error = CvException(
      CvErrorKind.unavailable,
      source: const AiUnavailableException('status 429'),
    );
    expect(error.message, contains('המכסה'));
  });

  test('the server timeout is short enough not to freeze the app', () {
    expect(serverTimeout, lessThanOrEqualTo(const Duration(seconds: 30)));
  });
}
