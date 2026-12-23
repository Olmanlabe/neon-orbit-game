import 'package:flutter/services.dart';

class NativeBridge {
  static const MethodChannel _channel = MethodChannel('com.neonorbit/native');

  static bool muted = false;

  static Future<void> init() async {
    muted = await getBool('muted', defaultValue: false);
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
    if (muted) return;
    _channel
        .invokeMethod('playSound', {'type': type, 'combo': combo})
        .catchError((_) {});
  }

  static void startMusic() {
    if (muted) return;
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

  static void hapticLight() => HapticFeedback.lightImpact();
  static void hapticMedium() => HapticFeedback.mediumImpact();
  static void hapticHeavy() => HapticFeedback.heavyImpact();
}
