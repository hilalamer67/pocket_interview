import 'dart:async';

import 'package:pocket_interview/services/speech_transcriber.dart';

/// Speech recognition driven by the test: [say], [endSession], [fail].
class FakeTranscriber implements SpeechTranscriber {
  FakeTranscriber({this.available = true});

  bool available;
  int starts = 0;
  int stops = 0;
  String? lastLocale;

  void Function(String, bool)? _onResult;
  void Function()? _onDone;
  void Function(SpeechErrorKind)? _onError;
  String _partial = '';

  @override
  Future<bool> initialize() async => available;

  @override
  Future<void> start({
    required String localeId,
    required void Function(String words, bool isFinal) onResult,
    required void Function() onDone,
    required void Function(SpeechErrorKind kind) onError,
  }) async {
    starts++;
    lastLocale = localeId;
    _onResult = onResult;
    _onDone = onDone;
    _onError = onError;
    _partial = '';
  }

  /// Words recognised in the current session.
  void say(String words, {bool isFinal = false}) {
    _partial = isFinal ? '' : words;
    _onResult?.call(words, isFinal);
  }

  /// The platform ends the session by itself (a pause in speech).
  void endSession() => _onDone?.call();

  void fail(SpeechErrorKind kind) => _onError?.call(kind);

  /// Like the real service: the pending words become final, then done.
  @override
  Future<void> stop() async {
    stops++;
    final pending = _partial;
    scheduleMicrotask(() {
      if (pending.isNotEmpty) _onResult?.call(pending, true);
      _onDone?.call();
    });
  }

  @override
  Future<void> cancel() async {}
}
