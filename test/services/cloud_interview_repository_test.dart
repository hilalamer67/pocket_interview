import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_interview/models/interview_result.dart';
import 'package:pocket_interview/services/cloud_interview_repository.dart';
import 'package:pocket_interview/services/prefs_interview_repository.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../result_factory.dart';

/// The server, with a switch for "no connection".
class FakeRemote implements RemoteInterviewStore {
  final Map<String, InterviewResult> rows = {};
  bool offline = false;

  void _check() {
    if (offline) throw Exception('offline');
  }

  @override
  Future<List<InterviewResult>> fetchAll() async {
    _check();
    return rows.values.toList();
  }

  @override
  Future<void> upsert(InterviewResult result) async {
    _check();
    rows[result.id] = result;
  }

  @override
  Future<void> delete(String id) async {
    _check();
    rows.remove(id);
  }

  @override
  Future<void> deleteAll() async {
    _check();
    rows.clear();
  }
}

void main() {
  late FakeRemote remote;
  late CloudInterviewRepository repository;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    remote = FakeRemote();
    repository = CloudInterviewRepository(remote);
  });

  Set<String> ids(List<InterviewResult> results) => {
    for (final r in results) r.id,
  };

  test('saves to the account and keeps a copy on the device', () async {
    await repository.loadAll();
    await repository.save(resultWithScores([7], id: 'a'));
    expect(remote.rows.keys, ['a']);
    expect(ids(await PrefsInterviewRepository().loadAll()), {'a'});
  });

  test('AC-2: interviews from the account show on a new device', () async {
    remote.rows['a'] = resultWithScores([7], id: 'a');
    expect(ids(await repository.loadAll()), {'a'});
    expect(ids(await PrefsInterviewRepository().loadAll()), {'a'});
  });

  test('AC-5: offline, the history comes from the device copy', () async {
    await repository.loadAll();
    await repository.save(resultWithScores([7], id: 'a'));
    remote.offline = true;
    expect(ids(await CloudInterviewRepository(remote).loadAll()), {'a'});
  });

  test(
    'saved offline: kept on the device, uploaded on the next load',
    () async {
      await repository.loadAll();
      remote.offline = true;
      await repository.save(resultWithScores([7], id: 'a')); // no throw
      expect(remote.rows, isEmpty);
      expect(await repository.sync(), isFalse);

      remote.offline = false;
      expect(ids(await repository.loadAll()), {'a'});
      expect(remote.rows.keys, ['a']);
      expect(await repository.sync(), isTrue);
    },
  );

  test('F6-8: interviews saved before signing in are uploaded once', () async {
    await PrefsInterviewRepository().save(resultWithScores([6], id: 'old'));
    expect(ids(await repository.loadAll()), {'old'});
    expect(remote.rows.keys, ['old']);

    // Deleted on another device: the upload does not bring it back.
    remote.rows.clear();
    expect(await CloudInterviewRepository(remote).loadAll(), isEmpty);
  });

  test('an interview deleted elsewhere disappears from the device', () async {
    remote.rows['a'] = resultWithScores([7], id: 'a');
    await repository.loadAll();
    remote.rows.clear();
    expect(await repository.loadAll(), isEmpty);
    expect(await PrefsInterviewRepository().loadAll(), isEmpty);
  });

  test('delete needs the server, so it never comes back', () async {
    await repository.loadAll();
    await repository.save(resultWithScores([7], id: 'a'));
    remote.offline = true;
    await expectLater(repository.delete('a'), throwsException);
    expect(ids(await PrefsInterviewRepository().loadAll()), {'a'});

    remote.offline = false;
    await repository.delete('a');
    expect(remote.rows, isEmpty);
    expect(await PrefsInterviewRepository().loadAll(), isEmpty);
  });

  test('F6-10: delete all clears the account and the device', () async {
    await repository.loadAll();
    await repository.save(resultWithScores([7], id: 'a'));
    await repository.save(resultWithScores([5], id: 'b'));
    await repository.deleteAll();
    expect(remote.rows, isEmpty);
    expect(await PrefsInterviewRepository().loadAll(), isEmpty);
  });

  test('F6-9: after sign-out the device keeps nothing', () async {
    await repository.loadAll();
    await repository.save(resultWithScores([7], id: 'a'));
    await repository.clearDevice();
    expect(await PrefsInterviewRepository().loadAll(), isEmpty);
    expect(remote.rows.keys, ['a']); // still in the account
  });
}
