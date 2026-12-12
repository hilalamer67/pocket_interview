import '../models/interview.dart';
import '../models/interview_settings.dart';

/// Result of building an interview from a job ad.
class GenerationResult {
  const GenerationResult.success(Interview this.interview, {this.backupCause})
    : jobDetected = true;

  /// The text did not look like a job ad (PRD section 09, "לא זוהתה משרה").
  const GenerationResult.noJobDetected()
    : interview = null,
      jobDetected = false,
      backupCause = null;

  final Interview? interview;
  final bool jobDetected;

  /// Why the AI could not answer, when the questions were built on the
  /// device instead, so the screen can tell the user. Null when the AI
  /// answered.
  final String? backupCause;

  bool get usedBackup => backupCause != null;
}

/// Builds interview questions from a job ad (FR-4).
///
/// The screens only know this interface, so the on-device implementation
/// ([LocalQuestionGenerator]) can later be replaced by an LLM behind a server
/// without touching the UI.
abstract interface class QuestionGenerator {
  /// Builds an interview for [settings].
  ///
  /// When [forceGeneral] is true, job-ad detection is skipped and a general
  /// interview is built (the user chose "ראיון כללי" after no job was found).
  Future<GenerationResult> generate(
    InterviewSettings settings, {
    bool forceGeneral = false,
  });
}
