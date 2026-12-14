import 'package:flutter_tts/flutter_tts.dart';

/// Service wrapping Flutter TTS for Japanese pronunciation & accent.
/// Gracefully handles missing TTS engines and voice selection.
class TtsService {
  final FlutterTts _tts = FlutterTts();
  bool _isInitialized = false;
  bool _isAvailable = false;
  double _speechRate = 0.5;
  Map<String, String>? _japaneseVoice;

  Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      await _tts.setSpeechRate(_speechRate);

      // Try setting multiple variations of Japanese locale
      bool langSet = false;
      final locales = ['ja-JP', 'ja_JP', 'ja'];
      for (final locale in locales) {
        final res = await _tts.setLanguage(locale);
        if (res == true || res == 1) {
          langSet = true;
          break;
        }
      }

      // Check available languages to determine availability
      final languages = await _tts.getLanguages;
      _isAvailable = langSet || (languages != null &&
          (languages as List).any((l) =>
              l.toString().toLowerCase().contains('ja') ||
              l.toString().toLowerCase().contains('jp')));

      // Attempt to select a native Japanese accent voice
      try {
        final voices = await _tts.getVoices;
        if (voices != null && voices is List) {
          for (final voice in voices) {
            if (voice is Map) {
              final locale = voice['locale']?.toString().toLowerCase() ?? '';
              final name = voice['name']?.toString().toLowerCase() ?? '';
              if (locale.contains('ja') || locale.contains('jp') || name.contains('ja') || name.contains('japanese')) {
                _japaneseVoice = {
                  'name': voice['name'].toString(),
                  'locale': voice['locale'].toString(),
                };
                await _tts.setVoice(_japaneseVoice!);
                break;
              }
            }
          }
        }
      } catch (_) {}

      _isInitialized = true;
    } catch (e) {
      _isAvailable = false;
      _isInitialized = true;
    }
  }


  bool get isAvailable => _isAvailable;
  double get speechRate => _speechRate;
  Map<String, String>? get selectedVoice => _japaneseVoice;

  Future<void> speak(String text, {bool slow = false}) async {
    if (!_isInitialized) await initialize();
    try {
      await _tts.stop();
      bool setOk = await _tts.setLanguage('ja-JP') == 1;
      if (!setOk) {
        setOk = await _tts.setLanguage('ja_JP') == 1;
      }
      if (!setOk) {
        await _tts.setLanguage('ja');
      }

      if (_japaneseVoice != null) {
        await _tts.setVoice(_japaneseVoice!);
      }
      await _tts.setSpeechRate(slow ? 0.28 : _speechRate);
      await _tts.setPitch(1.0);
      await _tts.speak(text);
    } catch (_) {}
  }


  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  void setSpeechRate(double rate) {
    _speechRate = rate.clamp(0.1, 1.0);
    _tts.setSpeechRate(_speechRate);
  }

  void dispose() {
    _tts.stop();
  }
}

