import 'dart:async';
import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'ai_tasks.dart';

/// The AI could not answer: no connection, not signed in, quota, timeout,
/// or a reply that does not match the expected shape (NFR-10).
class AiUnavailableException implements Exception {
  const AiUnavailableException(this.reason);
  final String reason;

  @override
  String toString() => 'AiUnavailableException($reason)';
}

/// Sends one request to the AI (feature 7).
abstract interface class AiClient {
  /// Throws [AiUnavailableException] on any failure.
  Future<Map<String, dynamic>> call(Map<String, dynamic> request);
}

/// Sends a prompt to one Gemini model and returns the reply's text.
typedef GeminiSend = Future<String?> Function(String model, AiPrompt prompt);

/// Gemini through Firebase AI Logic. The Gemini key is kept by Firebase on
/// Google's servers and never reaches the app or the repository (NFR-3).
class GeminiAiClient implements AiClient {
  GeminiAiClient({
    GeminiSend? send,
    this.models = defaultModels,
    this.perModelTimeout = const Duration(seconds: 12),
    this.timeout = defaultTimeout,
  }) : _send = send ?? _firebaseSend;

  /// Tried in order: a fast model first; if it is busy, over quota, slow
  /// or unknown, the next one.
  static const List<String> defaultModels = [
    'gemini-flash-lite-latest',
    'gemini-flash-latest',
  ];

  /// NFR-2: questions within 15 s, analysis within 10 s, plus a margin.
  static const Duration defaultTimeout = Duration(seconds: 30);

  final GeminiSend _send;
  final List<String> models;
  final Duration perModelTimeout;
  final Duration timeout;

  /// True when the app can reach the AI: Firebase is set up and a user is
  /// signed in. Tests never set up Firebase, so they use the local engine.
  static bool get isAvailable {
    try {
      return Firebase.apps.isNotEmpty &&
          FirebaseAuth.instance.currentUser != null;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> _firebaseSend(String model, AiPrompt prompt) async {
    final gemini = FirebaseAI.googleAI().generativeModel(
      model: model,
      systemInstruction: Content.system(prompt.system),
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseJsonSchema: prompt.schema,
        temperature: 0.6,
      ),
    );
    final response = await gemini.generateContent([
      Content.multi([
        if (prompt.pdf != null) InlineDataPart('application/pdf', prompt.pdf!),
        TextPart(prompt.text),
      ]),
    ]);
    return response.text;
  }

  @override
  Future<Map<String, dynamic>> call(Map<String, dynamic> request) async {
    final AiPrompt prompt;
    try {
      prompt = AiTasks.build(request);
    } on AiRequestException catch (error) {
      throw AiUnavailableException('bad request: ${error.reason}');
    }
    try {
      return await _askChecked(prompt).timeout(timeout);
    } on TimeoutException {
      throw const AiUnavailableException('timeout');
    }
  }

  /// NFR-10: a malformed reply is retried once, then reported, never used.
  Future<Map<String, dynamic>> _askChecked(AiPrompt prompt) async {
    Object? last;
    for (var attempt = 0; attempt < 2; attempt++) {
      final text = await _ask(prompt);
      try {
        final reply = jsonDecode(text);
        if (reply is! Map<String, dynamic>) {
          throw const FormatException('not an object');
        }
        return prompt.check(reply);
      } on FormatException catch (error) {
        last = error;
        debugPrint('Invalid AI output, attempt ${attempt + 1}: $error');
      }
    }
    throw AiUnavailableException('invalid output: $last');
  }

  Future<String> _ask(AiPrompt prompt) async {
    var quota = false;
    for (final model in models) {
      final started = DateTime.now();
      try {
        final text = await _send(model, prompt).timeout(perModelTimeout);
        debugPrint(
          '$model: ${DateTime.now().difference(started).inMilliseconds} ms',
        );
        if (text == null || text.trim().isEmpty) {
          throw const AiUnavailableException('no text');
        }
        return text;
      } on AiUnavailableException {
        rethrow;
      } on QuotaExceeded catch (error) {
        quota = true;
        debugPrint('$model: quota: $error');
      } on TimeoutException {
        debugPrint('$model: no reply after ${perModelTimeout.inSeconds} s');
      } on ServerException catch (error) {
        // Busy (503) or an unknown model: try the next one.
        debugPrint('$model: $error');
      } on InvalidApiKey catch (error) {
        throw AiUnavailableException('setup: $error');
      } on ServiceApiNotEnabled catch (error) {
        throw AiUnavailableException('setup: $error');
      } catch (error) {
        debugPrint('$model: request failed: $error');
      }
    }
    throw AiUnavailableException(quota ? 'quota' : 'busy');
  }
}
