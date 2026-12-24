import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel('com.neonorbit/native');

Future<int> getInt(String key, {int defaultValue = 0}) async {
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

Future<void> setInt(String key, int value) async {
  try {
    await _channel.invokeMethod('setInt', {'key': key, 'value': value});
  } catch (_) {}
}

Future<bool> getBool(String key, {bool defaultValue = false}) async {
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

Future<void> setBool(String key, bool value) async {
  try {
    await _channel.invokeMethod('setBool', {'key': key, 'value': value});
  } catch (_) {}
}

Future<String> getString(String key, {String defaultValue = ''}) async {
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

Future<void> setString(String key, String value) async {
  try {
    await _channel.invokeMethod('setString', {'key': key, 'value': value});
  } catch (_) {}
}

void playSound(String type, {int combo = 1}) {
  _channel
      .invokeMethod('playSound', {'type': type, 'combo': combo})
      .catchError((_) {});
}

void startMusic() {
  _channel.invokeMethod('startMusic').catchError((_) {});
}

void stopMusic() {
  _channel.invokeMethod('stopMusic').catchError((_) {});
}

void setMusicIntensity(int level) {
  _channel
      .invokeMethod('setMusicIntensity', {'level': level})
      .catchError((_) {});
}

void setAudioProfile(String profile) {
  _channel
      .invokeMethod('setAudioProfile', {'profile': profile})
      .catchError((_) {});
}

Future<bool> shareScoreCard(Uint8List pngBytes, String text) async {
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
