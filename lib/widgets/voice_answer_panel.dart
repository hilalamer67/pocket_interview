import 'package:material_ui/material_ui.dart';

import '../services/voice_recorder.dart';

/// "ענו בקול" on S4, and while recording: timer, live transcript and
/// "סיום" (feature 4: F4-1 – F4-3).
class VoiceAnswerPanel extends StatelessWidget {
  const VoiceAnswerPanel({
    super.key,
    required this.recorder,
    required this.onStart,
    required this.enabled,
    this.textDirection = TextDirection.rtl,
  });

  final VoiceRecorder recorder;
  final VoidCallback onStart;
  final bool enabled;
  final TextDirection textDirection;

  static String format(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: recorder,
      builder: (context, _) {
        if (!recorder.isActive) {
          return OutlinedButton.icon(
            key: const Key('voiceStartButton'),
            onPressed: enabled ? onStart : null,
            icon: const Icon(Icons.mic),
            label: const Text('ענו בקול'),
          );
        }
        return _Recording(recorder: recorder, textDirection: textDirection);
      },
    );
  }
}

class _Recording extends StatelessWidget {
  const _Recording({required this.recorder, required this.textDirection});

  final VoiceRecorder recorder;
  final TextDirection textDirection;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final live = recorder.liveText;
    final recording = recorder.isRecording;
    return Card(
      color: scheme.errorContainer.withValues(alpha: 0.35),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.fiber_manual_record,
                  color: recording ? scheme.error : scheme.outline,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(switch (recorder.state) {
                  VoiceState.starting => 'מתחיל…',
                  VoiceState.stopping => 'מסיים את התמלול…',
                  _ => 'מקליט',
                }, style: theme.textTheme.titleSmall),
                const Spacer(),
                // Timer against the 3-minute limit (FR-5), read left to right.
                Text(
                  '${VoiceAnswerPanel.format(recorder.elapsed)} / '
                  '${VoiceAnswerPanel.format(recorder.maxDuration)}',
                  key: const Key('voiceTimer'),
                  textDirection: TextDirection.ltr,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value:
                  recorder.elapsed.inSeconds / recorder.maxDuration.inSeconds,
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Text(
                live.isEmpty ? 'דברו עכשיו…' : live,
                textDirection: textDirection,
                style: live.isEmpty
                    ? TextStyle(color: scheme.outline)
                    : theme.textTheme.bodyLarge,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('voiceStopButton'),
              onPressed: recording ? recorder.stop : null,
              icon: const Icon(Icons.stop),
              label: const Text('סיום'),
            ),
          ],
        ),
      ),
    );
  }
}
