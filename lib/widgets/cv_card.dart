import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../core/utils/formatters.dart';
import '../services/app_settings.dart';
import '../services/cv_service.dart';
import '../services/error_messages.dart';
import '../state/cv_store.dart';
import 'interview_tile.dart';
import 'notice_banner.dart';

/// A file the user picked: its name and bytes.
typedef PickedFile = ({String name, Uint8List bytes});

/// "קורות חיים" in S8 (feature 5): upload, replace, delete (F5-1).
class CvCard extends StatelessWidget {
  const CvCard({super.key, required this.store, this.settings});

  final CvStore store;

  /// Injected in tests; the app keeps the consent on the device.
  final AppSettings? settings;

  /// Replaces the system file picker in tests.
  @visibleForTesting
  static Future<PickedFile?> Function()? pickOverride;

  static Future<PickedFile?> _pick() async {
    if (pickOverride != null) return pickOverride!();
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (file == null) return null;
    return (name: file.name, bytes: await file.readAsBytes());
  }

  /// F5-5: explained once, before the first upload.
  Future<bool> _consent(BuildContext context) async {
    final settings = this.settings ?? PrefsAppSettings();
    if (await settings.hasCvConsent()) return true;
    if (!context.mounted) return false;
    final agreed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.description_outlined),
        title: const Text('העלאת קורות חיים'),
        content: const Text(
          'הקובץ יישלח לשירות ה-AI (Google Gemini) כדי לקרוא אותו.\n\n'
          'נשמר רק סיכום: כישורים, ניסיון ופרויקטים, בלי שם, טלפון '
          'ופרטי קשר. קובץ ה-PDF עצמו לא נשמר.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ביטול'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('הבנתי, להעלות'),
          ),
        ],
      ),
    );
    if (agreed != true) return false;
    await settings.giveCvConsent();
    return true;
  }

  Future<void> _upload(BuildContext context) async {
    if (!await _consent(context)) return;
    final PickedFile? file;
    try {
      file = await _pick();
    } catch (error) {
      debugPrint('File picker failed: $error');
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'לא הצלחנו לפתוח את הקובץ. נסו שוב או בחרו קובץ אחר.',
              ),
            ),
          );
      }
      return;
    }
    if (file == null || !context.mounted) return; // cancelled
    final messenger = ScaffoldMessenger.of(context);
    try {
      await store.upload(file.name, file.bytes);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('קורות החיים נקראו ונשמרו')),
        );
    } on CvException catch (error) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              explainError(error, action: 'לא הצלחנו לשמור את קורות החיים'),
            ),
          ),
        );
    }
  }

  Future<void> _delete(BuildContext context) async {
    final confirmed = await confirmDelete(
      context,
      title: 'למחוק את קורות החיים?',
      message: 'הסיכום יימחק מהחשבון. הראיונות הבאים ייבנו רק מהמודעה.',
      confirmLabel: 'מחק',
    );
    if (!confirmed || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await store.delete();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('קורות החיים נמחקו')));
    } catch (error) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(explainError(error, action: 'המחיקה לא הצליחה')),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final cv = store.cv;
        final canRead = store.reader != null && !store.isBusy;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.description_outlined),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'קורות חיים',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (store.isBusy)
                  const Row(
                    key: Key('cvReading'),
                    children: [
                      SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 12),
                      Text('קורא את קורות החיים…'),
                    ],
                  )
                else if (cv == null && store.loadError != null)
                  NoticeBanner(message: store.loadError!, isError: true)
                else if (cv == null)
                  Text(
                    store.reader == null
                        ? 'כדי להעלות קורות חיים צריך להיות מחוברים לחשבון.'
                        : 'העלו קובץ PDF (עד 2MB), והראיון ישאל גם על '
                              'הניסיון והפרויקטים שלכם.',
                  )
                else ...[
                  Text(
                    cv.fileName,
                    textDirection: TextDirection.ltr,
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    'עודכן ${formatDate(cv.updatedAt)}',
                    style: theme.textTheme.bodySmall,
                  ),
                  if (cv.summary.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(cv.summary),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final skill in cv.skills)
                        Chip(
                          label: Text(skill),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${countLabel(cv.experience.length, one: 'תפקיד אחד', many: 'תפקידים')}'
                    ' · '
                    '${countLabel(cv.projects.length, one: 'פרויקט אחד', many: 'פרויקטים')}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('cvUploadButton'),
                        onPressed: canRead ? () => _upload(context) : null,
                        icon: const Icon(Icons.upload_file),
                        label: Text(cv == null ? 'העלאת קורות חיים' : 'החלפה'),
                      ),
                    ),
                    if (cv != null && !store.isBusy) ...[
                      const SizedBox(width: 8),
                      TextButton.icon(
                        key: const Key('cvDeleteButton'),
                        style: TextButton.styleFrom(
                          foregroundColor: theme.colorScheme.error,
                        ),
                        onPressed: () => _delete(context),
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('מחיקה'),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
