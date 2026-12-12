import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../core/utils/server_errors.dart';
import '../models/interview_result.dart';
import 'error_messages.dart';
import 'interview_repository.dart';
import 'prefs_interview_repository.dart';

/// The interviews of the signed-in user on the server (feature 6).
abstract interface class RemoteInterviewStore {
  Future<List<InterviewResult>> fetchAll();
  Future<void> upsert(InterviewResult result);
  Future<void> delete(String id);
  Future<void> deleteAll();
}

/// The `interviews` table in Supabase. Row-level security limits every
/// request to the rows of the signed-in user (F6-6, NFR-4), so the queries
/// do not filter by user themselves.
class SupabaseInterviewStore implements RemoteInterviewStore {
  SupabaseInterviewStore({sb.SupabaseClient? client})
    : _client = client ?? sb.Supabase.instance.client;

  static const String table = 'interviews';

  final sb.SupabaseClient _client;

  @override
  Future<List<InterviewResult>> fetchAll() async {
    final rows = await _client
        .from(table)
        .select('data')
        .timeout(serverTimeout);
    final results = <InterviewResult>[];
    for (final row in rows) {
      try {
        results.add(
          InterviewResult.fromJson(row['data'] as Map<String, dynamic>),
        );
      } catch (error) {
        debugPrint('Skipping a broken interview from the server: $error');
      }
    }
    return results;
  }

  @override
  Future<void> upsert(InterviewResult result) => _client
      .from(table)
      .upsert({
        'id': result.id,
        'completed_at': result.completedAt.toUtc().toIso8601String(),
        'data': result.toJson(),
      }, onConflict: 'user_id,id')
      .timeout(serverTimeout);

  @override
  Future<void> delete(String id) =>
      _client.from(table).delete().eq('id', id).timeout(serverTimeout);

  @override
  Future<void> deleteAll() =>
      // PostgREST refuses a delete without a filter; RLS keeps it to the user.
      _client.from(table).delete().neq('id', '').timeout(serverTimeout);
}

/// Interviews kept in the user's account, with a copy on the device so the
/// history shows without a connection (F6-7, NFR-12).
///
/// An interview saved while offline waits in a "pending" list and is
/// uploaded on the next load. Interviews saved on the device before the
/// first sign-in are uploaded once as well (F6-8).
class CloudInterviewRepository implements InterviewRepository {
  CloudInterviewRepository(
    this._remote, {
    PrefsInterviewRepository? cache,
    SharedPreferencesAsync? prefs,
  }) : _prefs = prefs ?? SharedPreferencesAsync(),
       _cache = cache ?? PrefsInterviewRepository(prefs: prefs);

  static const String pendingKey = 'pending_uploads_v1';

  /// Set once the interviews saved before feature 6 were marked for upload.
  static const String migratedKey = 'cloud_migrated_v1';

  final RemoteInterviewStore _remote;
  final PrefsInterviewRepository _cache;
  final SharedPreferencesAsync _prefs;

  /// Why the last load showed only the copy on the device, or null when the
  /// server answered.
  String? offlineReason;

  /// Why the last save reached only the device (it uploads later), or null
  /// when it reached the server.
  String? lastSaveOfflineReason;

  Future<Set<String>> _pending() async =>
      (await _prefs.getStringList(pendingKey) ?? const []).toSet();

  Future<void> _setPending(Set<String> ids) =>
      _prefs.setStringList(pendingKey, ids.toList());

  @override
  Future<List<InterviewResult>> loadAll() async {
    final local = await _cache.loadAll();
    var pending = await _pending();
    if (!(await _prefs.getBool(migratedKey) ?? false)) {
      pending = {...pending, for (final r in local) r.id};
      await _setPending(pending);
      await _prefs.setBool(migratedKey, true);
    }

    final List<InterviewResult> remote;
    try {
      remote = await _remote.fetchAll();
    } catch (error) {
      debugPrint('Offline, showing the copy on the device: $error');
      offlineReason = errorCause(error).cause;
      return local;
    }
    offlineReason = null;

    // Upload what was saved here and never reached the server.
    final merged = {for (final r in remote) r.id: r};
    final stillPending = <String>{};
    for (final r in local) {
      if (!pending.contains(r.id)) continue;
      try {
        await _remote.upsert(r);
        merged[r.id] = r;
      } catch (error) {
        debugPrint('Upload failed, will retry: $error');
        stillPending.add(r.id);
        merged[r.id] = r;
      }
    }
    await _setPending(stillPending);
    final results = merged.values.toList();
    await _cache.replaceAll(results);
    return results;
  }

  /// Saved on the device first, so nothing is lost offline (NFR-9).
  @override
  Future<void> save(InterviewResult result) async {
    await _cache.save(result);
    lastSaveOfflineReason = null;
    try {
      await _remote.upsert(result);
    } catch (error) {
      debugPrint('Saved on the device only, will upload later: $error');
      lastSaveOfflineReason = errorCause(error).cause;
      await _setPending({...await _pending(), result.id});
    }
  }

  /// Deleted on the server first: an offline delete would come back.
  @override
  Future<void> delete(String id) async {
    await _remote.delete(id);
    await _cache.delete(id);
    await _setPending({...await _pending()}..remove(id));
  }

  @override
  Future<void> deleteAll() async {
    await _remote.deleteAll();
    await _cache.deleteAll();
    await _setPending({});
  }

  /// Uploads what is waiting. Returns false when the server is unreachable.
  Future<bool> sync() async {
    try {
      await _remote.fetchAll();
    } catch (_) {
      return false;
    }
    await loadAll();
    return (await _pending()).isEmpty;
  }

  /// F6-9: after sign-out the device keeps nothing, so the next user of
  /// this device does not see it.
  Future<void> clearDevice() async {
    await _cache.deleteAll();
    await _setPending({});
  }
}
