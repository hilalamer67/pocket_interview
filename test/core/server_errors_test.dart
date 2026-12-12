import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_interview/core/utils/server_errors.dart';
import 'package:pocket_interview/services/auth_service.dart';

void main() {
  const fallback = 'המחיקה לא הצליחה. נסו שוב.';

  test('a timeout gets the "server not answering" message', () {
    expect(
      friendlyErrorMessage(TimeoutException('slow'), fallback: fallback),
      timeoutMessage,
    );
  });

  test('no connection gets the "no internet" message', () {
    for (final error in [
      Exception('ClientException: Failed to fetch'),
      Exception('SocketException: Connection refused'),
      Exception('Failed host lookup: example.com'),
    ]) {
      expect(
        friendlyErrorMessage(error, fallback: fallback),
        noConnectionMessage,
        reason: '$error',
      );
    }
  });

  test('any other error gets the screen\'s own message', () {
    expect(
      friendlyErrorMessage(StateError('boom'), fallback: fallback),
      fallback,
    );
  });

  test('a sign-in timeout has a clear message', () {
    expect(const AuthFailure(AuthFailureKind.timeout).message, timeoutMessage);
  });

  test('the server timeout is short enough not to freeze the app', () {
    expect(serverTimeout, lessThanOrEqualTo(const Duration(seconds: 30)));
  });
}
