import 'dart:async';
import 'dart:math';
import 'package:speech_to_text/speech_to_text.dart' as stt;

/// Evaluation result from speaking test
class SpeechMatchResult {
  final bool isMatch;
  final double score; // 0.0 to 1.0
  final String recognizedText;
  final String targetText;
  final String feedback;

  const SpeechMatchResult({
    required this.isMatch,
    required this.score,
    required this.recognizedText,
    required this.targetText,
    required this.feedback,
  });
}

/// Service handling speech recognition and pronunciation verification using real microphone.
class SpeechService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  double _soundLevel = 0.0;
  bool _isInitialized = false;

  bool get isListening => _isListening;
  double get soundLevel => _soundLevel;

  /// Evaluate if the spoken text matches the target word (Japanese/Kanji/Romaji/English).
  static SpeechMatchResult evaluateSpeech(String input, {
    required String targetJapanese,
    String? targetKanji,
    required String targetEnglish,
  }) {
    final cleanInput = input.trim().toLowerCase();
    if (cleanInput.isEmpty) {
      return const SpeechMatchResult(
        isMatch: false,
        score: 0.0,
        recognizedText: '',
        targetText: '',
        feedback: 'No speech detected. Tap mic and try again!',
      );
    }

    final targets = <String>[
      targetJapanese.toLowerCase(),
      if (targetKanji != null) targetKanji.toLowerCase(),
      targetEnglish.toLowerCase(),
    ];

    double maxScore = 0.0;
    String bestTarget = targetJapanese;

    for (final target in targets) {
      final score = _calculateSimilarity(cleanInput, target);
      if (score > maxScore) {
        maxScore = score;
        bestTarget = target;
      }
    }

    // Strict matching: must have high similarity score
    // For short Japanese words (1-3 chars), require exact or near-exact match
    final shortWordThreshold = targetJapanese.length <= 3 ? 0.85 : 0.75;
    final isMatch = maxScore >= shortWordThreshold;

    String feedback;
    if (maxScore >= 0.90) {
      feedback = '✨ Excellent pronunciation!';
    } else if (isMatch) {
      feedback = '👍 Good job! Keep practicing.';
    } else if (maxScore >= 0.50) {
      feedback = '🔄 Close! Try saying: "$targetJapanese"';
    } else {
      feedback = '💡 Try saying: "$targetJapanese"';
    }

    return SpeechMatchResult(
      isMatch: isMatch,
      score: maxScore,
      recognizedText: input,
      targetText: bestTarget,
      feedback: feedback,
    );
  }

  /// Calculates similarity between two strings (0.0 to 1.0)
  static double _calculateSimilarity(String s1, String s2) {
    if (s1 == s2) return 1.0;
    if (s1.isEmpty || s2.isEmpty) return 0.0;

    // Check substring match
    if (s1.contains(s2) || s2.contains(s1)) return 0.85;

    // Levenshtein distance calculation
    final len1 = s1.length;
    final len2 = s2.length;
    final matrix = List.generate(
      len1 + 1,
      (i) => List.generate(len2 + 1, (j) => 0),
    );

    for (int i = 0; i <= len1; i++) {
      matrix[i][0] = i;
    }
    for (int j = 0; j <= len2; j++) {
      matrix[0][j] = j;
    }

    for (int i = 1; i <= len1; i++) {
      for (int j = 1; j <= len2; j++) {
        final cost = s1[i - 1] == s2[j - 1] ? 0 : 1;
        matrix[i][j] = [
          matrix[i - 1][j] + 1,
          matrix[i][j - 1] + 1,
          matrix[i - 1][j - 1] + cost,
        ].reduce(min);
      }
    }

    final distance = matrix[len1][len2];
    final maxLen = max(len1, len2);
    return 1.0 - (distance / maxLen);
  }

  /// Check if speech recognition is available (requests mic permission)
  Future<bool> checkAvailability() async {
    if (_isInitialized) return true;
    try {
      _isInitialized = await _speech.initialize(
        onStatus: (_) {},
        onError: (_) {},
      );
      return _isInitialized;
    } catch (_) {
      return false;
    }
  }

  /// Start listening using real device microphone with Japanese locale
  Future<void> startListening({
    required Function(double level) onSoundLevel,
    required Function(String text) onResult,
    required String targetJapanese,
    String? targetKanji,
    required String targetEnglish,
    Duration duration = const Duration(seconds: 5),
  }) async {
    try {
      if (!_isInitialized) {
        _isInitialized = await _speech.initialize(
          onStatus: (status) {
            if (status == 'done' || status == 'notListening') {
              _isListening = false;
            }
          },
          onError: (errorNotification) {
            _isListening = false;
          },
        );
      }

      if (_isInitialized) {
        _isListening = true;

        String targetLocale = 'ja-JP';
        try {
          final locales = await _speech.locales();
          final jaLoc = locales.firstWhere(
            (loc) => loc.localeId.toLowerCase().startsWith('ja'),
            orElse: () => locales.first,
          );
          targetLocale = jaLoc.localeId;
        } catch (_) {}

        await _speech.listen(
          onResult: (result) {
            onResult(result.recognizedWords);
          },
          listenOptions: stt.SpeechListenOptions(
            listenFor: duration,
            pauseFor: const Duration(seconds: 4),
            localeId: targetLocale,
            partialResults: true,
            cancelOnError: false,
          ),
          onSoundLevelChange: (level) {
            _soundLevel = (level.abs() / 10.0).clamp(0.0, 1.0);
            onSoundLevel(_soundLevel);
          },
        );
      } else {
        // Fallback simulation if microphone initialization fails (e.g. desktop/simulator lack of permission)
        _isListening = true;
        Timer(const Duration(seconds: 3), () {
          _isListening = false;
          onResult(''); // Return empty to indicate no mic input was processed
        });
      }
    } catch (e) {
      _isListening = false;
    }
  }

  Future<void> stopListening() async {
    if (_isListening) {
      await _speech.stop();
      _isListening = false;
    }
  }

  void dispose() {
    stopListening();
  }
}

