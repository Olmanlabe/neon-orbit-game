import 'package:flutter/services.dart';
import 'native_bridge_stub.dart'
    if (dart.library.js_interop) 'native_bridge_web.dart' as impl;

class NativeBridge {
  static bool sfxEnabled = true;
  static bool musicEnabled = true;
  static bool hapticsEnabled = true;

  static bool get muted => !sfxEnabled && !musicEnabled;
  static set muted(bool v) {
    sfxEnabled = !v;
    musicEnabled = !v;
  }

  static Future<void> init() async {
    final hasV2 = await getBool('audio_v2', defaultValue: false);
    if (!hasV2) {
      final legacyMuted = await getBool('muted', defaultValue: false);
      sfxEnabled = !legacyMuted;
      musicEnabled = !legacyMuted;
      hapticsEnabled = true;
      await setBool('sfx_enabled', sfxEnabled);
      await setBool('music_enabled', musicEnabled);
      await setBool('haptics_enabled', hapticsEnabled);
      await setBool('audio_v2', true);
    } else {
      sfxEnabled = await getBool('sfx_enabled', defaultValue: true);
      musicEnabled = await getBool('music_enabled', defaultValue: true);
      hapticsEnabled = await getBool('haptics_enabled', defaultValue: true);
    }
  }

  static Future<int> getInt(String key, {int defaultValue = 0}) =>
      impl.getInt(key, defaultValue: defaultValue);

  static Future<void> setInt(String key, int value) => impl.setInt(key, value);

  static Future<bool> getBool(String key, {bool defaultValue = false}) =>
      impl.getBool(key, defaultValue: defaultValue);

  static Future<void> setBool(String key, bool value) =>
      impl.setBool(key, value);

  static Future<String> getString(String key, {String defaultValue = ''}) =>
      impl.getString(key, defaultValue: defaultValue);

  static Future<void> setString(String key, String value) =>
      impl.setString(key, value);

  static void playSound(String type, {int combo = 1}) {
    if (!sfxEnabled) return;
    impl.playSound(type, combo: combo);
  }

  static void startMusic() {
    if (!musicEnabled) return;
    impl.startMusic();
  }

  static void stopMusic() {
    impl.stopMusic();
  }

  static void setMusicIntensity(int level) {
    impl.setMusicIntensity(level);
  }

  static void setAudioProfile(String profile) {
    impl.setAudioProfile(profile);
  }

  static Future<bool> shareScoreCard(Uint8List pngBytes, String text) =>
      impl.shareScoreCard(pngBytes, text);

  static void hapticLight() {
    if (!hapticsEnabled) return;
    HapticFeedback.lightImpact();
  }

  static void hapticMedium() {
    if (!hapticsEnabled) return;
    HapticFeedback.mediumImpact();
  }

  static void hapticHeavy() {
    if (!hapticsEnabled) return;
    HapticFeedback.heavyImpact();
  }
}
