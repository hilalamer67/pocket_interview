import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/cv_profile.dart';
import 'ai_client.dart';

enum CvErrorKind { tooLarge, notPdf, notCv, unavailable }

/// Why a CV could not be read, with the message the user sees (F5 §5).
class CvException implements Exception {
  const CvException(this.kind);
  final CvErrorKind kind;

  String get message => switch (kind) {
    CvErrorKind.tooLarge => 'הקובץ גדול מ-2MB. נסו קובץ קטן יותר.',
    CvErrorKind.notPdf => 'אפשר להעלות רק קובץ PDF.',
    CvErrorKind.notCv => 'לא הצלחנו לזהות קורות חיים בקובץ. נסו קובץ אחר.',
    CvErrorKind.unavailable =>
      'אי אפשר לקרוא את הקובץ כרגע. בדקו את החיבור ונסו שוב.',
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
      throw const CvException(CvErrorKind.unavailable);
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

/// `users/{uid}/private/cv` in Cloud Firestore; the security rules keep
/// every user to their own document (F5-4).
class FirestoreCvRepository implements CvRepository {
  FirestoreCvRepository(String uid, {FirebaseFirestore? firestore})
    : _doc = (firestore ?? FirebaseFirestore.instance).doc(
        'users/$uid/private/cv',
      );

  final DocumentReference<Map<String, dynamic>> _doc;

  @override
  Future<CvProfile?> load() async {
    final snapshot = await _doc.get();
    final data = snapshot.data()?['data'];
    if (data is! Map) return null;
    try {
      return CvProfile.fromJson(Map<String, dynamic>.from(data));
    } catch (error) {
      debugPrint('Ignoring a broken CV summary: $error');
      return null;
    }
  }

  @override
  Future<void> save(CvProfile cv) => _doc.set({
    'fileName': cv.fileName,
    'data': cv.toJson(),
    'updatedAt': Timestamp.fromDate(cv.updatedAt),
  });

  @override
  Future<void> delete() => _doc.delete();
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
