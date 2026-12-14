import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_interview/screens/interview/interview_screen.dart';
import 'package:pocket_interview/services/speech_transcriber.dart';
import 'package:pocket_interview/services/voice_recorder.dart';

import '../fake_transcriber.dart';

// testWidgets gives fake time, so the 1-second timer can be advanced.
void main() {
  late FakeTranscriber fake;
  late VoiceRecorder recorder;
  late List<VoiceResult> results;

  Future<void> start(WidgetTester tester) async {
    fake = FakeTranscriber();
    recorder = VoiceRecorder(fake);
    results = [];
    addTearDown(recorder.dispose);
    await recorder.start(localeId: 'he-IL', onFinished: results.add);
  }

  testWidgets('records, shows the live text and the timer', (tester) async {
    await start(tester);
    expect(recorder.isRecording, isTrue);
    expect(fake.lastLocale, 'he-IL');

    await tester.pump(const Duration(seconds: 5));
    expect(recorder.elapsed, const Duration(seconds: 5));

    fake.say('בפרויקט');
    expect(recorder.liveText, 'בפרויקט');
    fake.say('בפרויקט הגמר', isFinal: true);
    fake.say('בניתי');
    expect(recorder.liveText, 'בפרויקט הגמר בניתי');

    await recorder.stop();
    expect(results.single.text, 'בפרויקט הגמר בניתי');
    expect(results.single.error, isNull);
    expect(results.single.reachedLimit, isFalse);
    expect(recorder.isActive, isFalse);
  });

  testWidgets('FR-5: stops by itself at 3:00 and keeps the text', (
    tester,
  ) async {
    await start(tester);
    fake.say('תשובה ארוכה מאוד', isFinal: true);
    await tester.pump(const Duration(seconds: 179));
    expect(results, isEmpty);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(results.single.reachedLimit, isTrue);
    expect(results.single.text, 'תשובה ארוכה מאוד');
    expect(fake.stops, 1);
  });

  testWidgets('F4-9: a pause ends the session; recording carries on', (
    tester,
  ) async {
    await start(tester);
    fake.say('אחת', isFinal: true);
    fake.endSession();
    expect(fake.starts, 2);
    expect(recorder.isRecording, isTrue);

    fake.say('שתיים'); // never finalised before the pause
    fake.endSession();
    fake.say('שלוש', isFinal: true);
    await recorder.stop();
    expect(results.single.text, 'אחת שתיים שלוש');
  });

  testWidgets('silence is not fatal, but endless empty sessions stop', (
    tester,
  ) async {
    await start(tester);
    fake.fail(SpeechErrorKind.noSpeech);
    expect(recorder.isRecording, isTrue);
    for (var i = 0; i < VoiceRecorder.maxEmptyRestarts; i++) {
      fake.endSession();
    }
    expect(results.single.error, SpeechErrorKind.noSpeech);
    expect(recorder.isActive, isFalse);
  });

  testWidgets('a blocked microphone ends the recording with that error', (
    tester,
  ) async {
    await start(tester);
    fake.fail(SpeechErrorKind.permissionDenied);
    expect(results.single.error, SpeechErrorKind.permissionDenied);
    expect(recorder.isActive, isFalse);
  });

  testWidgets('no speech recognition: unavailable, nothing starts', (
    tester,
  ) async {
    fake = FakeTranscriber(available: false);
    recorder = VoiceRecorder(fake);
    addTearDown(recorder.dispose);
    results = [];
    await recorder.start(localeId: 'he-IL', onFinished: results.add);
    expect(results.single.error, SpeechErrorKind.unavailable);
    expect(fake.starts, 0);
  });

  testWidgets('stopping without words reports no speech', (tester) async {
    await start(tester);
    await recorder.stop();
    expect(results.single.text, isEmpty);
    expect(results.single.error, SpeechErrorKind.noSpeech);
  });

  test('platform error messages map to error kinds', () {
    SpeechErrorKind kind(String m) => DeviceSpeechTranscriber.kindOf(m);
    expect(kind('not-allowed'), SpeechErrorKind.permissionDenied);
    expect(kind('error_permission'), SpeechErrorKind.permissionDenied);
    expect(kind('no-speech'), SpeechErrorKind.noSpeech);
    expect(kind('error_no_match'), SpeechErrorKind.noSpeech);
    expect(kind('audio-capture'), SpeechErrorKind.microphone);
    expect(kind('error_audio_error'), SpeechErrorKind.microphone);
    expect(kind('network'), SpeechErrorKind.network);
    expect(kind('error_network_timeout'), SpeechErrorKind.network);
    expect(kind('error_server'), SpeechErrorKind.server);
    expect(kind('error_server_disconnected'), SpeechErrorKind.server);
    expect(kind('error_client'), SpeechErrorKind.serviceFailed);
    expect(kind('error_recognizer_busy'), SpeechErrorKind.busy);
    expect(kind('error_language_unavailable'), SpeechErrorKind.language);
    expect(kind('language-not-supported'), SpeechErrorKind.language);
    expect(kind('error_too_many_requests'), SpeechErrorKind.tooManyRequests);
    expect(
      kind('error_insufficient_permissions'),
      SpeechErrorKind.permissionDenied,
    );
    expect(kind('error_speech_timeout'), SpeechErrorKind.noSpeech);
    expect(kind('aborted'), SpeechErrorKind.aborted);
    expect(kind('something_new'), SpeechErrorKind.other);
  });

  test('every voice error message says why the recording failed', () {
    for (final kind in [...SpeechErrorKind.values, null]) {
      final message = voiceErrorMessage(kind);
      expect(message, isNotEmpty, reason: '$kind');
      if (kind != SpeechErrorKind.aborted) {
        expect(message, contains(':'), reason: '$kind has no cause');
      }
    }
  });
}
