import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsStore extends ChangeNotifier {
  static const _kSoundEnabled = 'nv_sound_enabled';
  static const _kHapticsEnabled = 'nv_haptics_enabled';
  static const _kOnboardingSeen = 'nv_onboarding_seen';

  final SharedPreferences _prefs;

  bool _soundEnabled = true;
  bool _hapticsEnabled = true;
  bool _onboardingSeen = false;

  SettingsStore(this._prefs) {
    _soundEnabled = _prefs.getBool(_kSoundEnabled) ?? true;
    _hapticsEnabled = _prefs.getBool(_kHapticsEnabled) ?? true;
    _onboardingSeen = _prefs.getBool(_kOnboardingSeen) ?? false;
  }

  bool get soundEnabled => _soundEnabled;
  bool get hapticsEnabled => _hapticsEnabled;
  bool get onboardingSeen => _onboardingSeen;

  Future<void> setSoundEnabled(bool value) async {
    _soundEnabled = value;
    await _prefs.setBool(_kSoundEnabled, value);
    notifyListeners();
  }

  Future<void> setHapticsEnabled(bool value) async {
    _hapticsEnabled = value;
    await _prefs.setBool(_kHapticsEnabled, value);
    notifyListeners();
  }

  Future<void> markOnboardingSeen() async {
    _onboardingSeen = true;
    await _prefs.setBool(_kOnboardingSeen, true);
    notifyListeners();
  }
}
