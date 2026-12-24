import 'package:flutter/services.dart';

/// Why dictation ended without words.
enum DictationProblem { permission, noSpeech, offline, language, unavailable }

/// Speaks a question into the Analyst's message box, with Android's own speech
/// recognition. The text is never sent by itself.
class AiDictation {
  static const channel = MethodChannel('storely/ai/dictation');

  /// Shared with the Biller, which owns the microphone permission prompt.
  static const _audio = MethodChannel('storely/assist/audio');

  /// False on phones without speech recognition: the mic is then hidden.
  static Future<bool> available() async {
    try {
      return await channel.invokeMethod<bool>('available') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// `en-IN` writes English words, `hi-IN` writes Hindi. Hinglish is spoken
  /// Hindi, so it uses the Hindi recogniser too.
  static String recognizer(String language, String appLanguage) =>
      switch (language) {
        'hi' || 'hinglish' => 'hi-IN',
        'en' => 'en-IN',
        _ => appLanguage == 'hi' ? 'hi-IN' : 'en-IN',
      };

  bool _ended = false;

  /// Listens until the user pauses or taps finish. Returns null when
  /// cancelled. Throws a [DictationProblem].
  Future<String?> listen(
    String language, {
    required void Function(String words) onWords,
  }) async {
    try {
      if (await _audio.invokeMethod<bool>('permission') != true) {
        throw DictationProblem.permission;
      }
      if (_ended) return null;
      channel.setMethodCallHandler((call) async {
        final words = call.arguments;
        if (!_ended &&
            call.method == 'words' &&
            words is String &&
            words.isNotEmpty) {
          onWords(words);
        }
      });
      final text = await channel.invokeMethod<String>('listen', {
        'language': language,
      });
      return _ended ? null : text;
    } on PlatformException catch (e) {
      if (_ended || e.code == 'cancelled') return null;
      throw switch (e.code) {
        'permission' => DictationProblem.permission,
        'no_speech' => DictationProblem.noSpeech,
        'network' => DictationProblem.offline,
        'language' => DictationProblem.language,
        _ => DictationProblem.unavailable,
      };
    } on MissingPluginException {
      throw DictationProblem.unavailable;
    } finally {
      _ended = true;
    }
  }

  /// The user has finished speaking. The words still arrive.
  void finish() => _tell('finish');

  /// Stops and keeps nothing more.
  void cancel() {
    if (_ended) return;
    _ended = true;
    _tell('cancel');
  }

  Future<void> _tell(String action) async {
    try {
      await channel.invokeMethod<void>(action);
    } catch (_) {
      // Nothing was listening.
    }
  }
}
