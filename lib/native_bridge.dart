import 'package:flutter/services.dart';

class NativeBridge {
  static const MethodChannel _channel = MethodChannel('com.neonorbit/native');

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

  static Future<int> getInt(String key, {int defaultValue = 0}) async {
    try {
      final res = await _channel.invokeMethod<int>('getInt', {
        'key': key,
        'default': defaultValue,
      });
      return res ?? defaultValue;
    } catch (_) {
      return defaultValue;
    }
  }

  static Future<void> setInt(String key, int value) async {
    try {
      await _channel.invokeMethod('setInt', {'key': key, 'value': value});
    } catch (_) {}
  }

  static Future<bool> getBool(String key, {bool defaultValue = false}) async {
    try {
      final res = await _channel.invokeMethod<bool>('getBool', {
        'key': key,
        'default': defaultValue,
      });
      return res ?? defaultValue;
    } catch (_) {
      return defaultValue;
    }
  }

  static Future<void> setBool(String key, bool value) async {
    try {
      await _channel.invokeMethod('setBool', {'key': key, 'value': value});
    } catch (_) {}
  }

  static Future<String> getString(String key, {String defaultValue = ''}) async {
    try {
      final res = await _channel.invokeMethod<String>('getString', {
        'key': key,
        'default': defaultValue,
      });
      return res ?? defaultValue;
    } catch (_) {
      return defaultValue;
    }
  }

  static Future<void> setString(String key, String value) async {
    try {
      await _channel.invokeMethod('setString', {'key': key, 'value': value});
    } catch (_) {}
  }

  static void playSound(String type, {int combo = 1}) {
    if (!sfxEnabled) return;
    _channel
        .invokeMethod('playSound', {'type': type, 'combo': combo})
        .catchError((_) {});
  }

  static void startMusic() {
    if (!musicEnabled) return;
    _channel.invokeMethod('startMusic').catchError((_) {});
  }

  static void stopMusic() {
    _channel.invokeMethod('stopMusic').catchError((_) {});
  }

  static void setMusicIntensity(int level) {
    _channel.invokeMethod('setMusicIntensity', {'level': level}).catchError((_) {});
  }

  static Future<bool> shareScoreCard(Uint8List pngBytes, String text) async {
    try {
      final res = await _channel.invokeMethod<bool>('shareScoreCard', {
        'bytes': pngBytes,
        'text': text,
      });
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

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
