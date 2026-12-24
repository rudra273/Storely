import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Reads one chat reply aloud with the phone's own voice, only after a tap on
/// Listen. No text leaves the phone and no AI limit is used.
class AiSpeaker {
  AiSpeaker._();
  static final instance = AiSpeaker._();
  static const channel = MethodChannel('storely/assist/speech');

  /// The chat reply being read.
  final reading = ValueNotifier<String?>(null);

  /// Completes when the reply has been read. False only when this phone has no
  /// voice for the language.
  Future<bool> read(String id, String text, {String language = 'en'}) async {
    reading.value = id;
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
    } finally {
      // Another reply may have started meanwhile.
      if (reading.value == id) reading.value = null;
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
