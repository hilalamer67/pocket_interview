import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/interview_result.dart';
import 'interview_repository.dart';

/// Saves interviews on the device with `shared_preferences`
/// (localStorage on the web). Each interview is one JSON string in a list.
class PrefsInterviewRepository implements InterviewRepository {
  PrefsInterviewRepository({SharedPreferencesAsync? prefs})
    : _prefs = prefs ?? SharedPreferencesAsync();

  /// Versioned, so a future format can migrate old data.
  static const String storageKey = 'interviews_v1';

  final SharedPreferencesAsync _prefs;

  Future<List<String>> _raw() async =>
      await _prefs.getStringList(storageKey) ?? const [];

  @override
  Future<List<InterviewResult>> loadAll() async {
    final results = <InterviewResult>[];
    for (final entry in await _raw()) {
      // F3-12: one broken entry must not hide the others or crash the app.
      try {
        results.add(
          InterviewResult.fromJson(jsonDecode(entry) as Map<String, dynamic>),
        );
      } catch (error) {
        debugPrint('Skipping a broken saved interview: $error');
      }
    }
    return results;
  }

  @override
  Future<void> save(InterviewResult result) async {
    final kept = [
      for (final entry in await _raw())
        if (_idOf(entry) != result.id) entry,
    ];
    await _prefs.setStringList(storageKey, [
      ...kept,
      jsonEncode(result.toJson()),
    ]);
  }

  @override
  Future<void> delete(String id) async {
    await _prefs.setStringList(storageKey, [
      for (final entry in await _raw())
        if (_idOf(entry) != id) entry,
    ]);
  }

  @override
  Future<void> deleteAll() => _prefs.remove(storageKey);

  /// Replaces everything kept on the device (the cloud copy, feature 6).
  Future<void> replaceAll(List<InterviewResult> results) =>
      _prefs.setStringList(storageKey, [
        for (final r in results) jsonEncode(r.toJson()),
      ]);

  /// The interview id of a stored entry, or null if it cannot be read.
  static String? _idOf(String entry) {
    try {
      final json = jsonDecode(entry) as Map<String, dynamic>;
      return (json['interview'] as Map<String, dynamic>)['id'] as String?;
    } catch (_) {
      return null;
    }
  }
}
