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

  /// The microphone could not record (another app may be using it).
  microphone,

  /// The speech service on the device failed, e.g. its language pack is
  /// missing (Android `error_client`).
  serviceFailed,

  /// The speech service is busy with another request.
  busy,

  /// The interview language is not available for speech recognition.
  language,

  /// The speech server answered with an error.
  server,

  /// Too many recognition requests in a short time.
  tooManyRequests,

  /// The recording was stopped before it finished.
  aborted,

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
  ///
  /// Android: `error_*` codes of SpeechRecognizer. Browser: Web Speech API
  /// error names (`not-allowed`, `no-speech`, `audio-capture`...).
  static SpeechErrorKind kindOf(String message) {
    final m = message.toLowerCase();
    if (m.contains('permission') ||
        m.contains('not-allowed') ||
        m.contains('service-not-allowed')) {
      return SpeechErrorKind.permissionDenied;
    }
    if (m.contains('no_match') ||
        m.contains('no-speech') ||
        m.contains('speech_timeout')) {
      return SpeechErrorKind.noSpeech;
    }
    if (m.contains('audio')) return SpeechErrorKind.microphone;
    if (m.contains('language')) return SpeechErrorKind.language;
    if (m.contains('too_many')) return SpeechErrorKind.tooManyRequests;
    if (m.contains('busy')) return SpeechErrorKind.busy;
    if (m.contains('network')) return SpeechErrorKind.network;
    if (m.contains('server')) return SpeechErrorKind.server;
    if (m.contains('client')) return SpeechErrorKind.serviceFailed;
    if (m.contains('aborted')) return SpeechErrorKind.aborted;
    return SpeechErrorKind.other;
  }
}
