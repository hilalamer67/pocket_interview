import 'package:shared_preferences/shared_preferences.dart';

/// Small settings kept on the device.
abstract interface class AppSettings {
  /// NFR-6: the user read how voice answers work and agreed.
  Future<bool> hasVoiceConsent();
  Future<void> giveVoiceConsent();

  /// F5-5: the user read how CV upload works and agreed.
  Future<bool> hasCvConsent();
  Future<void> giveCvConsent();
}

class PrefsAppSettings implements AppSettings {
  PrefsAppSettings({SharedPreferencesAsync? prefs}) : _given = prefs;

  static const String voiceConsentKey = 'voice_consent_v1';
  static const String cvConsentKey = 'cv_consent_v1';

  final SharedPreferencesAsync? _given;

  /// Created on first use, so building a screen never touches storage.
  late final SharedPreferencesAsync _prefs = _given ?? SharedPreferencesAsync();

  @override
  Future<bool> hasVoiceConsent() async =>
      await _prefs.getBool(voiceConsentKey) ?? false;

  @override
  Future<void> giveVoiceConsent() => _prefs.setBool(voiceConsentKey, true);

  @override
  Future<bool> hasCvConsent() async =>
      await _prefs.getBool(cvConsentKey) ?? false;

  @override
  Future<void> giveCvConsent() => _prefs.setBool(cvConsentKey, true);
}

/// Kept in memory only. Used in tests.
class InMemoryAppSettings implements AppSettings {
  InMemoryAppSettings({this.voiceConsent = false, this.cvConsent = false});

  bool voiceConsent;
  bool cvConsent;

  @override
  Future<bool> hasVoiceConsent() async => voiceConsent;

  @override
  Future<void> giveVoiceConsent() async => voiceConsent = true;

  @override
  Future<bool> hasCvConsent() async => cvConsent;

  @override
  Future<void> giveCvConsent() async => cvConsent = true;
}
