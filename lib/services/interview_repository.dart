import '../models/interview_result.dart';

/// Where finished interviews are kept (FR-10, FR-11).
///
/// The app uses `PrefsInterviewRepository` (on the device). A server-backed
/// version can replace it later without changing the screens.
abstract interface class InterviewRepository {
  /// Every saved interview, in no particular order. Broken entries are skipped.
  Future<List<InterviewResult>> loadAll();

  /// Adds the interview, or replaces the one with the same id.
  Future<void> save(InterviewResult result);

  Future<void> delete(String id);

  Future<void> deleteAll();
}

/// Keeps interviews in memory only. Used in tests.
class InMemoryInterviewRepository implements InterviewRepository {
  InMemoryInterviewRepository([List<InterviewResult> initial = const []]) {
    for (final r in initial) {
      _items[r.id] = r;
    }
  }

  final Map<String, InterviewResult> _items = {};

  @override
  Future<List<InterviewResult>> loadAll() async => _items.values.toList();

  @override
  Future<void> save(InterviewResult result) async => _items[result.id] = result;

  @override
  Future<void> delete(String id) async => _items.remove(id);

  @override
  Future<void> deleteAll() async => _items.clear();
}
