import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// The AI could not answer: no connection, not signed in, quota, timeout,
/// or a reply that does not match the expected shape (NFR-10).
class AiUnavailableException implements Exception {
  const AiUnavailableException(this.reason);
  final String reason;

  @override
  String toString() => 'AiUnavailableException($reason)';
}

/// Sends one request to the server's AI function (feature 7).
abstract interface class AiClient {
  /// Throws [AiUnavailableException] on any failure.
  Future<Map<String, dynamic>> call(Map<String, dynamic> request);
}

/// The `ai` Edge Function in Supabase. The signed-in user's token goes
/// with the request; the Gemini key stays on the server (NFR-3).
class SupabaseAiClient implements AiClient {
  SupabaseAiClient({sb.SupabaseClient? client, this.timeout = defaultTimeout})
    : _client = client ?? sb.Supabase.instance.client;

  /// NFR-2: questions within 15 s, analysis within 10 s, plus a margin.
  /// The server tries two models, up to 12 s each.
  static const Duration defaultTimeout = Duration(seconds: 30);

  static const String functionName = 'ai';

  final sb.SupabaseClient _client;
  final Duration timeout;

  /// True when the app can reach the AI: Supabase is set up and a user is
  /// signed in. Tests never set up Supabase, so they use the local engine.
  static bool get isAvailable {
    try {
      return sb.Supabase.instance.client.auth.currentUser != null;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Map<String, dynamic>> call(Map<String, dynamic> request) async {
    try {
      final response = await _client.functions
          .invoke(functionName, body: request)
          .timeout(timeout);
      final data = response.data;
      if (data is Map<String, dynamic>) return data;
      throw const AiUnavailableException('unexpected reply');
    } on AiUnavailableException {
      rethrow;
    } on sb.FunctionException catch (error) {
      debugPrint('AI function error ${error.status}: ${error.details}');
      // Status 0: the request never reached the server (no internet, DNS,
      // connection reset...). Keep the details so the cause can be named.
      throw AiUnavailableException(
        error.status == 0
            ? 'network: ${error.details} ${error.reasonPhrase ?? ''}'
            : 'status ${error.status}',
      );
    } on TimeoutException {
      throw const AiUnavailableException('timeout');
    } catch (error) {
      debugPrint('AI request failed: $error');
      throw AiUnavailableException('$error');
    }
  }
}
