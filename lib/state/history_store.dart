import 'package:flutter/foundation.dart';

import '../models/interview_result.dart';
import '../services/interview_repository.dart';

/// The saved interviews the screens show, kept in step with the repository.
/// S2, S6, S7 and S8 listen to it, so a save or delete shows everywhere.
class HistoryStore extends ChangeNotifier {
  HistoryStore(this._repository);

  InterviewRepository _repository;
  InterviewRepository get repository => _repository;

  List<InterviewResult> _items = const [];
  bool _isLoaded = false;
  bool _loadFailed = false;

  /// Newest first (FR-10).
  List<InterviewResult> get items => _items;
  bool get isLoaded => _isLoaded;
  bool get loadFailed => _loadFailed;
  InterviewResult? get latest => _items.isEmpty ? null : _items.first;

  /// Oldest first, for the chart (FR-15).
  List<InterviewResult> get chronological => _items.reversed.toList();

  /// Shows the interviews of another account (feature 6).
  Future<void> useRepository(InterviewRepository repository) {
    _repository = repository;
    _items = const [];
    _isLoaded = false;
    _loadFailed = false;
    notifyListeners();
    return load();
  }

  Future<void> load() async {
    final repository = _repository;
    try {
      final items = await repository.loadAll();
      if (repository != _repository) return; // switched account meanwhile
      _setItems(items);
      _loadFailed = false;
    } catch (error) {
      debugPrint('Could not load saved interviews: $error');
      _loadFailed = true;
    }
    _isLoaded = true;
    notifyListeners();
  }

  /// F3-4. Throws if the repository could not save.
  Future<void> save(InterviewResult result) async {
    await _repository.save(result);
    _setItems([
      for (final r in _items)
        if (r.id != result.id) r,
      result,
    ]);
    notifyListeners();
  }

  /// F3-6.
  Future<void> delete(String id) async {
    await _repository.delete(id);
    _setItems([
      for (final r in _items)
        if (r.id != id) r,
    ]);
    notifyListeners();
  }

  /// F3-7.
  Future<void> deleteAll() async {
    await _repository.deleteAll();
    _items = const [];
    notifyListeners();
  }

  InterviewResult? byId(String id) {
    for (final r in _items) {
      if (r.id == id) return r;
    }
    return null;
  }

  void _setItems(List<InterviewResult> items) {
    _items = List.unmodifiable(
      [...items]..sort((a, b) => b.completedAt.compareTo(a.completedAt)),
    );
  }
}
