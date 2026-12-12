import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../core/utils/server_errors.dart';
import '../models/cv_profile.dart';
import 'ai_client.dart';
import 'error_messages.dart';

enum CvErrorKind { tooLarge, notPdf, notCv, unavailable, saveFailed }

/// Why a CV could not be read, with the message the user sees (F5 §5).
class CvException implements Exception {
  const CvException(this.kind, {this.source});
  final CvErrorKind kind;

  /// The error behind [CvErrorKind.unavailable] and
  /// [CvErrorKind.saveFailed], used to tell the user why.
  final Object? source;

  String get _because {
    final source = this.source;
    if (source == null) return 'בדקו את החיבור ונסו שוב.';
    final c = errorCause(source);
    return '${c.cause}. ${c.advice}'.trim();
  }

  String get message => switch (kind) {
    CvErrorKind.tooLarge => 'הקובץ גדול מ-2MB. נסו קובץ קטן יותר.',
    CvErrorKind.notPdf => 'אפשר להעלות רק קובץ PDF.',
    CvErrorKind.notCv => 'לא הצלחנו לזהות קורות חיים בקובץ. נסו קובץ אחר.',
    CvErrorKind.unavailable => 'אי אפשר לקרוא את הקובץ כרגע: $_because',
    CvErrorKind.saveFailed =>
      'קורות החיים נקראו, אבל לא הצלחנו לשמור אותם בחשבון: $_because',
  };

  @override
  String toString() => 'CvException($kind)';
}

/// Sends a CV to the server's AI to be read (F5-3).
class CvReader {
  CvReader(this._client);

  static const int maxBytes = 2 * 1024 * 1024;

  final AiClient _client;

  /// F5-2: checked before anything is sent.
  static void check(String fileName, Uint8List bytes) {
    final isPdf =
        bytes.length >= 4 &&
        bytes[0] == 0x25 && // %PDF
        bytes[1] == 0x50 &&
        bytes[2] == 0x44 &&
        bytes[3] == 0x46;
    if (!fileName.toLowerCase().endsWith('.pdf') || !isPdf) {
      throw const CvException(CvErrorKind.notPdf);
    }
    if (bytes.length > maxBytes) throw const CvException(CvErrorKind.tooLarge);
  }

  Future<CvProfile> read(
    String fileName,
    Uint8List bytes, {
    String language = 'he',
  }) async {
    check(fileName, bytes);
    final Map<String, dynamic> reply;
    try {
      reply = await _client.call({
        'action': 'read_cv',
        'language': language,
        'pdfBase64': base64Encode(bytes),
      });
    } on AiUnavailableException catch (error) {
      debugPrint('CV not read: $error');
      throw CvException(CvErrorKind.unavailable, source: error);
    }
    return parse(reply, fileName);
  }

  @visibleForTesting
  static CvProfile parse(Map<String, dynamic> reply, String fileName) {
    if (reply['isCv'] != true) throw const CvException(CvErrorKind.notCv);
    List<String> list(String key) => [
      for (final s in reply[key] as List? ?? const [])
        if (s is String && s.trim().isNotEmpty) s.trim(),
    ];
    final skills = list('skills');
    if (skills.isEmpty) throw const CvException(CvErrorKind.notCv);
    return CvProfile(
      fileName: fileName,
      summary: (reply['summary'] as String? ?? '').trim(),
      skills: skills.take(10).toList(),
      experience: list('experience').take(5).toList(),
      projects: list('projects').take(5).toList(),
      updatedAt: DateTime.now(),
    );
  }
}

/// Where the user's CV summary is kept.
abstract interface class CvRepository {
  Future<CvProfile?> load();
  Future<void> save(CvProfile cv);
  Future<void> delete();
}

/// The `cv_profiles` table; RLS keeps every user to their own row (F5-4).
class SupabaseCvRepository implements CvRepository {
  SupabaseCvRepository({sb.SupabaseClient? client})
    : _client = client ?? sb.Supabase.instance.client;

  static const String table = 'cv_profiles';

  final sb.SupabaseClient _client;

  @override
  Future<CvProfile?> load() async {
    final row = await _client
        .from(table)
        .select('data')
        .maybeSingle()
        .timeout(serverTimeout);
    if (row == null) return null;
    try {
      return CvProfile.fromJson(row['data'] as Map<String, dynamic>);
    } catch (error) {
      debugPrint('Ignoring a broken CV summary: $error');
      return null;
    }
  }

  @override
  Future<void> save(CvProfile cv) => _client
      .from(table)
      .upsert({
        'file_name': cv.fileName,
        'data': cv.toJson(),
        'updated_at': cv.updatedAt.toUtc().toIso8601String(),
      }, onConflict: 'user_id')
      .timeout(serverTimeout);

  @override
  Future<void> delete() =>
      // PostgREST refuses a delete without a filter; RLS keeps it to the user.
      _client
          .from(table)
          .delete()
          .not('user_id', 'is', null)
          .timeout(serverTimeout);
}

/// Kept in memory only. Used in tests and when signed out.
class InMemoryCvRepository implements CvRepository {
  InMemoryCvRepository([this.cv]);

  CvProfile? cv;

  @override
  Future<CvProfile?> load() async => cv;

  @override
  Future<void> save(CvProfile cv) async => this.cv = cv;

  @override
  Future<void> delete() async => cv = null;
}
