import 'dart:async';

import 'package:flutter/foundation.dart';

import 'speech_transcriber.dart';

enum VoiceState { idle, starting, recording, stopping }

/// How a voice answer ended.
class VoiceResult {
  const VoiceResult({
    required this.text,
    this.error,
    this.reachedLimit = false,
  });

  /// Everything recognised, trimmed; may be empty.
  final String text;
  final SpeechErrorKind? error;

  /// True when the 3-minute limit stopped the recording (FR-5).
  final bool reachedLimit;
}

/// One voice answer on S4 (feature 4): the timer, the 3-minute limit, the
/// live transcript, and restarting recognition after a pause (F4-9).
class VoiceRecorder extends ChangeNotifier {
  VoiceRecorder(this._transcriber, {this.maxDuration = defaultMaxDuration});

  static const Duration defaultMaxDuration = Duration(minutes: 3);

  /// After this many sessions in a row that end without any words, give up
  /// (the service keeps ending at once, e.g. a broken microphone).
  static const int maxEmptyRestarts = 5;

  final SpeechTranscriber _transcriber;
  final Duration maxDuration;

  VoiceState _state = VoiceState.idle;
  Duration _elapsed = Duration.zero;
  String _committed = '';
  String _partial = '';
  int _emptyRestarts = 0;
  bool _sessionHadWords = false;
  String _localeId = 'he-IL';
  Timer? _ticker;
  void Function(VoiceResult)? _onFinished;
  Completer<void>? _sessionEnded;

  VoiceState get state => _state;
  bool get isActive => _state != VoiceState.idle;
  bool get isRecording => _state == VoiceState.recording;
  Duration get elapsed => _elapsed;

  /// The transcript so far, including words still being recognised.
  String get liveText => _join(_committed, _partial);

  /// Starts a voice answer. [onFinished] is called once, when the user
  /// stops, the time runs out, or an error ends it.
  Future<void> start({
    required String localeId,
    required void Function(VoiceResult result) onFinished,
  }) async {
    if (isActive) return;
    _localeId = localeId;
    _onFinished = onFinished;
    _committed = '';
    _partial = '';
    _elapsed = Duration.zero;
    _emptyRestarts = 0;
    _setState(VoiceState.starting);

    final available = await _transcriber.initialize();
    if (!available) {
      _finish(error: SpeechErrorKind.unavailable);
      return;
    }
    if (_state != VoiceState.starting) return; // stopped meanwhile
    _setState(VoiceState.recording);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      _elapsed += const Duration(seconds: 1);
      notifyListeners();
      if (_elapsed >= maxDuration) stop(reachedLimit: true);
    });
    await _listen();
  }

  /// "סיום": ends the recording and reports the transcript.
  Future<void> stop({bool reachedLimit = false}) async {
    if (_state == VoiceState.starting) {
      _finish();
      return;
    }
    if (_state != VoiceState.recording) return;
    _setState(VoiceState.stopping);
    _ticker?.cancel();
    _sessionEnded = Completer<void>();
    await _transcriber.stop();
    // Wait briefly for the final result of the session.
    await _sessionEnded!.future.timeout(
      const Duration(seconds: 2),
      onTimeout: () {},
    );
    _finish(reachedLimit: reachedLimit);
  }

  /// Ends without reporting (the screen is closing).
  Future<void> cancel() async {
    if (!isActive) return;
    _ticker?.cancel();
    _onFinished = null;
    _setState(VoiceState.idle);
    await _transcriber.cancel();
  }

  Future<void> _listen() async {
    _sessionHadWords = false;
    try {
      await _transcriber.start(
        localeId: _localeId,
        onResult: _onResult,
        onDone: _onSessionDone,
        onError: _onError,
      );
    } catch (_) {
      _finish(error: SpeechErrorKind.other);
    }
  }

  void _onResult(String words, bool isFinal) {
    if (!isActive) return;
    if (words.trim().isNotEmpty) _sessionHadWords = true;
    if (isFinal) {
      _committed = _join(_committed, words);
      _partial = '';
    } else {
      _partial = words;
    }
    notifyListeners();
  }

  void _onSessionDone() {
    // Keep words that never got a final result.
    _committed = _join(_committed, _partial);
    _partial = '';
    if (_state == VoiceState.stopping) {
      if (!(_sessionEnded?.isCompleted ?? true)) _sessionEnded!.complete();
      return;
    }
    if (_state != VoiceState.recording) return;
    // F4-9: recognition ended by itself (a pause); carry on listening.
    _emptyRestarts = _sessionHadWords ? 0 : _emptyRestarts + 1;
    if (_emptyRestarts >= maxEmptyRestarts) {
      _finish(error: _committed.isEmpty ? SpeechErrorKind.noSpeech : null);
      return;
    }
    _listen();
  }

  void _onError(SpeechErrorKind kind) {
    if (!isActive) return;
    // Silence is not fatal while recording: the session restarts on done.
    if (kind == SpeechErrorKind.noSpeech && _state == VoiceState.recording) {
      return;
    }
    if (_state == VoiceState.stopping) return;
    _ticker?.cancel();
    _transcriber.cancel();
    _finish(error: kind);
  }

  void _finish({SpeechErrorKind? error, bool reachedLimit = false}) {
    _ticker?.cancel();
    final text = _join(_committed, _partial).trim();
    final callback = _onFinished;
    _onFinished = null;
    _partial = '';
    _setState(VoiceState.idle);
    callback?.call(
      VoiceResult(
        text: text,
        error: error ?? (text.isEmpty ? SpeechErrorKind.noSpeech : null),
        reachedLimit: reachedLimit,
      ),
    );
  }

  void _setState(VoiceState state) {
    _state = state;
    notifyListeners();
  }

  static String _join(String a, String b) {
    final left = a.trim();
    final right = b.trim();
    if (left.isEmpty) return right;
    if (right.isEmpty) return left;
    return '$left $right';
  }

  @override
  void dispose() {
    _ticker?.cancel();
    if (isActive) _transcriber.cancel();
    super.dispose();
  }
}
