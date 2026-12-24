import 'dart:js_interop';
import 'dart:typed_data';

@JS('OrbelisWeb.getPref')
external JSString? _jsGetPref(JSString key);

@JS('OrbelisWeb.setPref')
external void _jsSetPref(JSString key, JSString value);

@JS('OrbelisWeb.playSound')
external void _jsPlaySound(JSString type, JSNumber combo);

@JS('OrbelisWeb.startMusic')
external void _jsStartMusic();

@JS('OrbelisWeb.stopMusic')
external void _jsStopMusic();

@JS('OrbelisWeb.setMusicIntensity')
external void _jsSetMusicIntensity(JSNumber level);

@JS('OrbelisWeb.setAudioProfile')
external void _jsSetAudioProfile(JSString profile);

@JS('OrbelisWeb.shareScoreCard')
external JSPromise<JSBoolean> _jsShareScoreCard(
  JSUint8Array bytes,
  JSString text,
);

Future<int> getInt(String key, {int defaultValue = 0}) async {
  try {
    final raw = _jsGetPref(key.toJS)?.toDart;
    if (raw == null) return defaultValue;
    return int.tryParse(raw) ?? defaultValue;
  } catch (_) {
    return defaultValue;
  }
}

Future<void> setInt(String key, int value) async {
  try {
    _jsSetPref(key.toJS, value.toString().toJS);
  } catch (_) {}
}

Future<bool> getBool(String key, {bool defaultValue = false}) async {
  try {
    final raw = _jsGetPref(key.toJS)?.toDart;
    if (raw == null) return defaultValue;
    return raw == 'true' || raw == '1';
  } catch (_) {
    return defaultValue;
  }
}

Future<void> setBool(String key, bool value) async {
  try {
    _jsSetPref(key.toJS, (value ? 'true' : 'false').toJS);
  } catch (_) {}
}

Future<String> getString(String key, {String defaultValue = ''}) async {
  try {
    final raw = _jsGetPref(key.toJS)?.toDart;
    return raw ?? defaultValue;
  } catch (_) {
    return defaultValue;
  }
}

Future<void> setString(String key, String value) async {
  try {
    _jsSetPref(key.toJS, value.toJS);
  } catch (_) {}
}

void playSound(String type, {int combo = 1}) {
  try {
    _jsPlaySound(type.toJS, combo.toJS);
  } catch (_) {}
}

void startMusic() {
  try {
    _jsStartMusic();
  } catch (_) {}
}

void stopMusic() {
  try {
    _jsStopMusic();
  } catch (_) {}
}

void setMusicIntensity(int level) {
  try {
    _jsSetMusicIntensity(level.toJS);
  } catch (_) {}
}

void setAudioProfile(String profile) {
  try {
    _jsSetAudioProfile(profile.toJS);
  } catch (_) {}
}

Future<bool> shareScoreCard(Uint8List pngBytes, String text) async {
  try {
    final res = await _jsShareScoreCard(pngBytes.toJS, text.toJS).toDart;
    return res.toDart;
  } catch (_) {
    return false;
  }
}
