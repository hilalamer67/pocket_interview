import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_interview/services/prefs_interview_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../result_factory.dart';

void main() {
  late PrefsInterviewRepository repository;

  setUp(() {
    // A fresh, empty device storage for every test.
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    repository = PrefsInterviewRepository();
  });

  test('AC-6: saved interviews load back with every answer', () async {
    await repository.save(resultWithScores([7, null, 5], id: 'a'));
    // A new repository, like reopening the app.
    final loaded = await PrefsInterviewRepository().loadAll();
    expect(loaded, hasLength(1));
    expect(loaded.single.id, 'a');
    expect(loaded.single.overallScore, 6);
    expect(loaded.single.skipped, {2});
    expect(loaded.single.latestFor(1)!.feedback.improvedAnswer, 'improved 7');
  });

  test('saving the same id replaces it', () async {
    await repository.save(resultWithScores([4], id: 'a'));
    await repository.save(resultWithScores([9], id: 'a'));
    final loaded = await repository.loadAll();
    expect(loaded, hasLength(1));
    expect(loaded.single.overallScore, 9);
  });

  test('F3-6 / F3-7: delete one, then delete all', () async {
    await repository.save(resultWithScores([4], id: 'a'));
    await repository.save(resultWithScores([9], id: 'b'));
    await repository.delete('a');
    expect((await repository.loadAll()).map((r) => r.id), ['b']);
    await repository.deleteAll();
    expect(await repository.loadAll(), isEmpty);
  });

  test('F3-12: a broken entry is skipped, the rest still load', () async {
    await repository.save(resultWithScores([8], id: 'good'));
    final prefs = SharedPreferencesAsync();
    final raw = await prefs.getStringList(PrefsInterviewRepository.storageKey);
    await prefs.setStringList(PrefsInterviewRepository.storageKey, [
      '{not json',
      '{"interview": {"id": "x"}}',
      ...raw!,
    ]);

    final loaded = await repository.loadAll();
    expect(loaded.map((r) => r.id), ['good']);
    // Saving still works with the broken entries there.
    await repository.save(resultWithScores([6], id: 'new'));
    expect((await repository.loadAll()).map((r) => r.id), ['good', 'new']);
  });
}
