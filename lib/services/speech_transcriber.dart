import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Why speech could not be turned into text (feature 4, section 5).
enum SpeechErrorKind {
  /// No speech recognition on this device or browser (e.g. Firefox).
  unavailable,

  /// The user (or the browser) blocked the microphone.
  permissionDenied,

  /// Nothing was said, or nothing could be recognised.
  noSpeech,

  /// The recognition service could not be reached.
  network,

  other,
}

/// Turns speech into text (FR-6). The app uses [DeviceSpeechTranscriber];
/// tests use a fake. A server-side service can replace it later.
///
/// One [start] is one recognition session. The platform may end a session
/// on its own (after a pause in speech); [onDone] reports that.
abstract interface class SpeechTranscriber {
  /// False when speech recognition is not available here.
  Future<bool> initialize();

  Future<void> start({
    required String localeId,
    required void Function(String words, bool isFinal) onResult,
    required void Function() onDone,
    required void Function(SpeechErrorKind kind) onError,
  });

  /// Ends the session; a final result may still arrive before [onDone].
  Future<void> stop();

  /// Ends the session and drops any pending result.
  Future<void> cancel();
}

/// Speech recognition of the device, through the `speech_to_text` package:
/// the Web Speech API in Chrome, the OS service on Android and iOS.
/// No audio is recorded or stored by the app (F4-7).
class DeviceSpeechTranscriber implements SpeechTranscriber {
  final SpeechToText _speech = SpeechToText();
  bool? _available;

  void Function(String, bool)? _onResult;
  void Function()? _onDone;
  void Function(SpeechErrorKind)? _onError;

  @override
  Future<bool> initialize() async {
    if (_available != null) return _available!;
    try {
      _available = await _speech.initialize(
        onStatus: _handleStatus,
        onError: _handleError,
      );
    } catch (error) {
      debugPrint('Speech recognition unavailable: $error');
      _available = false;
    }
    return _available!;
  }

  @override
  Future<void> start({
    required String localeId,
    required void Function(String words, bool isFinal) onResult,
    required void Function() onDone,
    required void Function(SpeechErrorKind kind) onError,
  }) async {
    _onResult = onResult;
    _onDone = onDone;
    _onError = onError;
    await _speech.listen(
      onResult: (SpeechRecognitionResult r) =>
          _onResult?.call(r.recognizedWords, r.finalResult),
      listenOptions: SpeechListenOptions(
        localeId: localeId,
        listenMode: ListenMode.dictation,
        partialResults: true,
        cancelOnError: true,
        listenFor: const Duration(minutes: 3),
        pauseFor: const Duration(seconds: 10),
      ),
    );
  }

  @override
  Future<void> stop() => _speech.stop();

  @override
  Future<void> cancel() => _speech.cancel();

  void _handleStatus(String status) {
    if (status == SpeechToText.doneStatus) _onDone?.call();
  }

  void _handleError(SpeechRecognitionError error) {
    debugPrint('Speech recognition error: ${error.errorMsg}');
    _onError?.call(kindOf(error.errorMsg));
  }

  /// Maps the platform's error message (Android, iOS or the browser).
  @visibleForTesting
  static SpeechErrorKind kindOf(String message) {
    final m = message.toLowerCase();
    if (m.contains('permission') || m.contains('not-allowed')) {
      return SpeechErrorKind.permissionDenied;
    }
    if (m.contains('audio-capture') || m.contains('audio')) {
      return SpeechErrorKind.unavailable;
    }
    if (m.contains('no_match') ||
        m.contains('no-speech') ||
        m.contains('speech_timeout')) {
      return SpeechErrorKind.noSpeech;
    }
    if (m.contains('network')) return SpeechErrorKind.network;
    return SpeechErrorKind.other;
  }
}
