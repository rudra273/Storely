import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Reads Storely AI replies aloud with the phone's own voice, only while the
/// merchant has switched it on. The choice stays on this phone. No text leaves
/// it and no AI limit is used.
class AiSpeaker extends ValueNotifier<bool> {
  AiSpeaker._() : super(false);
  static final instance = AiSpeaker._();
  static const channel = MethodChannel('storely/assist/speech');
  static const _key = 'storely_ai_speaker';
  bool _loaded = false;

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    final prefs = await SharedPreferences.getInstance();
    value = prefs.getBool(_key) ?? false;
  }

  Future<void> turn(bool on) async {
    _loaded = true;
    value = on;
    if (!on) await stop();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, on);
  }

  /// Completes when the line has been read. False only when this phone has no
  /// voice for the language. Speech never fails a bill or an answer.
  Future<bool> say(String text, {String language = 'en'}) async {
    if (!value) return true;
    final hindi =
        language == 'hi' ||
        language == 'hinglish' ||
        RegExp(r'[\u0900-\u097f]').hasMatch(text);
    try {
      return await channel.invokeMethod<bool>('speak', {
            'text': text,
            'language': hindi ? 'hi' : 'en',
          }) ??
          true;
    } catch (_) {
      return true;
    }
  }

  /// The phone's media volume is at zero, so nothing would be heard.
  Future<bool> silent() async {
    try {
      return await channel.invokeMethod<bool>('silent') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> stop() async {
    try {
      await channel.invokeMethod<void>('stop');
    } catch (_) {
      // Nothing was playing.
    }
  }
}
