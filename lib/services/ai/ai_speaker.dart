import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Reads Storely AI lines aloud with the phone's own voice: in New Bill while
/// the merchant has switched it on, in chat only when they tap Listen. The
/// choice stays on this phone. No text leaves it and no AI limit is used.
class AiSpeaker extends ValueNotifier<bool> {
  AiSpeaker._() : super(false);
  static final instance = AiSpeaker._();
  static const channel = MethodChannel('storely/assist/speech');
  static const _key = 'storely_ai_speaker';
  bool _loaded = false;

  /// The chat reply being read after a tap on Listen.
  final reading = ValueNotifier<String?>(null);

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
    return _speak(text, language);
  }

  /// Reads one chat reply because the merchant asked for it, whatever the
  /// New Bill switch says. Completes like [say].
  Future<bool> read(String id, String text, {String language = 'en'}) async {
    reading.value = id;
    try {
      return await _speak(text, language);
    } finally {
      // Another reply may have started meanwhile.
      if (reading.value == id) reading.value = null;
    }
  }

  Future<bool> _speak(String text, String language) async {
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
    reading.value = null;
    try {
      await channel.invokeMethod<void>('stop');
    } catch (_) {
      // Nothing was playing.
    }
  }
}
