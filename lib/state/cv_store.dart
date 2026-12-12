import 'package:flutter/foundation.dart';

import '../models/cv_profile.dart';
import '../services/ai_client.dart';
import '../services/cv_service.dart';
import '../services/error_messages.dart';

/// The signed-in user's CV summary (feature 5), shared by S3 and S8.
class CvStore extends ChangeNotifier {
  CvStore({CvRepository? repository, this.reader})
    : _repository = repository ?? InMemoryCvRepository();

  /// Null when the AI cannot be reached (signed out, tests without one).
  CvReader? reader;
  CvRepository _repository;

  CvProfile? _cv;
  bool _busy = false;
  String? _loadError;

  /// Why the saved CV could not be loaded, or null.
  String? get loadError => _loadError;

  CvProfile? get cv => _cv;
  bool get hasCv => _cv != null;

  /// Reading a new file.
  bool get isBusy => _busy;

  /// Shows another account's CV (feature 6).
  Future<void> useRepository(
    CvRepository repository, {
    CvReader? reader,
  }) async {
    _repository = repository;
    this.reader = reader;
    _cv = null;
    _loadError = null;
    notifyListeners();
    try {
      final cv = await repository.load();
      if (repository != _repository) return; // switched meanwhile
      _cv = cv;
    } catch (error) {
      debugPrint('Could not load the CV: $error');
      if (repository != _repository) return;
      _loadError = explainError(
        error,
        action: 'לא הצלחנו לטעון את קורות החיים השמורים',
      );
    }
    notifyListeners();
  }

  /// AC-1. Throws [CvException]; the previous CV stays on failure (AC-3).
  Future<void> upload(String fileName, Uint8List bytes) async {
    final reader = this.reader;
    if (reader == null) {
      throw const CvException(
        CvErrorKind.unavailable,
        source: AiUnavailableException('status 401'),
      );
    }
    CvReader.check(fileName, bytes);
    _busy = true;
    notifyListeners();
    try {
      final cv = await reader.read(fileName, bytes);
      try {
        await _repository.save(cv);
      } catch (error) {
        debugPrint('Could not save the CV: $error');
        throw CvException(CvErrorKind.saveFailed, source: error);
      }
      _cv = cv;
      _loadError = null;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// AC-4, F5-8.
  Future<void> delete() async {
    await _repository.delete();
    _cv = null;
    notifyListeners();
  }
}
