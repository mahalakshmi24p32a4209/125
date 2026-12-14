import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../models/vocabulary_word.dart';
import '../../data/vocabulary_data.dart';
import '../../services/spaced_repetition_service.dart';
import '../../utils/constants.dart';
import '../../providers/tts_provider.dart';

import '../../services/speech_service.dart';

enum _QuestionType {
  japaneseToEnglish,
  englishToJapanese,
  kanjiToEnglish,
  listeningToEnglish,
  listeningToJapanese,
  speakingPractice,
}

class QuizScreen extends StatefulWidget {
  final List<VocabularyWord> words;
  final int? lessonId;

  const QuizScreen({super.key, required this.words, this.lessonId});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen>
    with SingleTickerProviderStateMixin {
  late List<_Question> _questions;
  int _currentIdx = 0;
  bool _answered = false;
  String? _selectedAnswer;
  int _correctCount = 0;

  late AnimationController _feedbackCtrl;
  late Animation<double> _feedbackScale;

  @override
  void initState() {
    super.initState();
    _buildQuestions();

    _feedbackCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _feedbackScale = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _feedbackCtrl, curve: Curves.elasticOut),
    );

    _autoPlayAudioIfNeeded();
  }

  void _autoPlayAudioIfNeeded() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_currentIdx < _questions.length) {
        final q = _questions[_currentIdx];
        if (q.type == _QuestionType.listeningToEnglish ||
            q.type == _QuestionType.listeningToJapanese) {
          try {
            context.read<TtsProvider>().speak(q.word.japanese);
          } catch (_) {}
        }
      }
    });
  }

  void _buildQuestions() {
    final rng = Random();
    final questions = <_Question>[];

    for (final word in widget.words) {
      final types = <_QuestionType>[
        _QuestionType.japaneseToEnglish,
        _QuestionType.englishToJapanese,
        _QuestionType.listeningToEnglish,
        _QuestionType.listeningToJapanese,
        _QuestionType.speakingPractice,
        if (word.kanji != null) _QuestionType.kanjiToEnglish,
      ];
      types.shuffle(rng);
      final type = types.first;

      final distractors = getOtherWords(word.id, count: 3);
      List<String> choices;
      String correct;
      String prompt;

      switch (type) {
        case _QuestionType.japaneseToEnglish:
        case _QuestionType.listeningToEnglish:
          correct = word.english;
          choices = [correct, ...distractors.map((w) => w.english)];
          prompt = word.japanese;
          break;
        case _QuestionType.englishToJapanese:
        case _QuestionType.listeningToJapanese:
          correct = word.japanese;
          choices = [correct, ...distractors.map((w) => w.japanese)];
          prompt = word.english;
          break;
        case _QuestionType.speakingPractice:
          correct = word.japanese;
          choices = [];
          prompt = word.english;
          break;
        case _QuestionType.kanjiToEnglish:
          correct = word.english;
          choices = [correct, ...distractors.map((w) => w.english)];
          prompt = word.kanji ?? word.japanese;
          break;
      }

      choices.shuffle(rng);
      questions.add(_Question(
        word: word,
        type: type,
        prompt: prompt,
        choices: choices,
        correctAnswer: correct,
      ));
    }

    questions.shuffle(rng);
    // Limit to 10 questions max per quiz
    _questions = questions.take(10).toList();
  }

  Future<void> _onAnswer(String answer) async {
    if (_answered) return;
    final isCorrect = answer == _questions[_currentIdx].correctAnswer;
    final state = context.read<AppState>();
    final word = _questions[_currentIdx].word;

    setState(() {
      _answered = true;
      _selectedAnswer = answer;
      if (isCorrect) _correctCount++;
    });

    _feedbackCtrl.forward(from: 0);

    await state.recordWordAnswer(
      word.id,
      isCorrect ? SRQuality.easy : SRQuality.hard,
    );

    await Future.delayed(const Duration(milliseconds: 1400));
    if (mounted) {
      if (_currentIdx >= _questions.length - 1) {
        _finishQuiz();
      } else {
        setState(() {
          _currentIdx++;
          _answered = false;
          _selectedAnswer = null;
        });
        _autoPlayAudioIfNeeded();
      }
    }
  }

  void _finishQuiz() async {
    final accuracyPct = _questions.isEmpty
        ? 0
        : (_correctCount * 100 ~/ _questions.length);

    try {
      await context.read<AppState>().recordQuizScore(widget.lessonId, accuracyPct);
    } catch (_) {}

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: _QuizResultSheet(
            correct: _correctCount,
            total: _questions.length,
            accuracyPct: accuracyPct,
            onDone: () => Navigator.of(context)
              ..pop()
              ..pop(),
            onRetry: () {
              Navigator.of(context).pop();
              setState(() {
                _buildQuestions();
                _currentIdx = 0;
                _answered = false;
                _selectedAnswer = null;
                _correctCount = 0;
              });
            },
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _feedbackCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Quiz')),
        body: Center(
          child: Text(
            'No words available',
            style: GoogleFonts.nunito(fontSize: 18),
          ),
        ),
      );
    }

    final q = _questions[_currentIdx];
    final progress = (_currentIdx + 1) / _questions.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quiz'),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Text(
                '${_currentIdx + 1} / ${_questions.length}',
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimens.paddingLg,
            vertical: AppDimens.paddingMd,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Progress
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: AppColors.surfaceVariant,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(AppColors.secondary),
                ),
              ),
              const SizedBox(height: 16),

              // Score
              Row(
                children: [
                  _ScorePill(
                    icon: '✅',
                    value: _correctCount,
                    color: AppColors.green,
                  ),
                  const SizedBox(width: 8),
                  _ScorePill(
                    icon: '❌',
                    value: _currentIdx - _correctCount,
                    color: AppColors.primary,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Question label
              Text(
                _questionLabel(q.type),
                style: GoogleFonts.nunito(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),

              if (q.type == _QuestionType.speakingPractice)
                Expanded(
                  child: _QuizSpeakingCard(
                    word: q.word,
                    answered: _answered,
                    onCompleted: (isCorrect) => _onAnswer(isCorrect ? q.correctAnswer : 'INCORRECT_SPEECH'),
                  ),
                )
              else ...[
                // Prompt card — reduced vertical padding for smaller screens
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFFFEBEB), Color(0xFFFFF5F5)],
                    ),
                    borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Column(
                    children: [
                      if (q.type == _QuestionType.listeningToEnglish ||
                          q.type == _QuestionType.listeningToJapanese) ...[
                        ElevatedButton.icon(
                          onPressed: () {
                            try {
                              context.read<TtsProvider>().speak(q.word.japanese);
                            } catch (_) {}
                          },
                          icon: const Icon(Icons.volume_up_rounded, size: 24),
                          label: const Text('Replay Audio'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _answered ? q.word.japanese : '🔊 (Audio Prompt)',
                          style: GoogleFonts.notoSansJp(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ] else ...[
                        Text(
                          q.prompt,
                          style: q.type == _QuestionType.englishToJapanese
                              ? GoogleFonts.nunito(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                )
                              : GoogleFonts.notoSansJp(
                                  fontSize: 38,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                          textAlign: TextAlign.center,
                        ),
                        if (q.type != _QuestionType.englishToJapanese) ...[
                          const SizedBox(height: 10),
                          ElevatedButton.icon(
                            onPressed: () {
                              try {
                                context.read<TtsProvider>().speak(q.prompt);
                              } catch (_) {}
                            },
                            icon: const Icon(Icons.volume_up_rounded, size: 16),
                            label: const Text('Listen'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.secondaryLight,
                              foregroundColor: AppColors.secondary,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(50)),
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Choices
                Expanded(
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 2.0,
                    ),
                    itemCount: q.choices.length,
                    itemBuilder: (context, i) {
                      final choice = q.choices[i];
                      final isSelected = choice == _selectedAnswer;
                      final isCorrect = choice == q.correctAnswer;

                      Color bg = Colors.white;
                      Color border = AppColors.surfaceVariant;
                      Color text = AppColors.textPrimary;

                      if (_answered) {
                        if (isCorrect) {
                          bg = AppColors.greenLight;
                          border = AppColors.green;
                          text = AppColors.green;
                        } else if (isSelected) {
                          bg = const Color(0xFFFFE5E5);
                          border = AppColors.primary;
                          text = AppColors.primary;
                        }
                      }

                      return GestureDetector(
                        onTap: _answered ? null : () => _onAnswer(choice),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius:
                                BorderRadius.circular(AppDimens.radiusMd),
                            border: Border.all(color: border, width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              child: Text(
                                choice,
                                style: (q.type == _QuestionType.englishToJapanese ||
                                        q.type == _QuestionType.listeningToJapanese)
                                    ? GoogleFonts.notoSansJp(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                        color: text,
                                      )
                                    : GoogleFonts.nunito(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: text,
                                      ),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],

              // Feedback — AnimatedSize prevents layout overflow when banner appears
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                child: _answered
                    ? Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: ScaleTransition(
                          scale: _feedbackScale,
                          child: _FeedbackBanner(
                            correct: _selectedAnswer == q.correctAnswer,
                            correctAnswer: q.correctAnswer,
                            word: q.word,
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }


  String _questionLabel(_QuestionType type) {
    switch (type) {
      case _QuestionType.japaneseToEnglish:
        return 'What does this mean?';
      case _QuestionType.englishToJapanese:
        return 'How do you say this in Japanese?';
      case _QuestionType.kanjiToEnglish:
        return 'What does this kanji mean?';
      case _QuestionType.listeningToEnglish:
        return '🔊 Listen carefully & choose the English meaning';
      case _QuestionType.listeningToJapanese:
        return '🔊 Listen carefully & choose the Japanese word';
      case _QuestionType.speakingPractice:
        return '🗣️ Speaking Test — Say in Japanese out loud';
    }
  }

}

class _ScorePill extends StatelessWidget {
  final String icon;
  final int value;
  final Color color;

  const _ScorePill({required this.icon, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$icon $value',
        style: GoogleFonts.nunito(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _FeedbackBanner extends StatelessWidget {
  final bool correct;
  final String correctAnswer;
  final VocabularyWord word;

  const _FeedbackBanner({
    required this.correct,
    required this.correctAnswer,
    required this.word,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: correct ? AppColors.greenLight : const Color(0xFFFFE5E5),
        borderRadius: BorderRadius.circular(AppDimens.radiusMd),
        border: Border.all(
          color: correct ? AppColors.green : AppColors.primary,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Text(
            correct ? '✨' : '💡',
            style: const TextStyle(fontSize: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  correct ? 'Correct!' : 'Not quite!',
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: correct ? AppColors.green : AppColors.primary,
                  ),
                ),
                if (!correct)
                  Text(
                    '${word.japanese} = ${word.english}',
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          if (correct)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.green,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '+${AppConstants.xpCorrectAnswer} XP',
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _QuizResultSheet extends StatelessWidget {
  final int correct, total, accuracyPct;
  final VoidCallback onDone, onRetry;

  const _QuizResultSheet({
    required this.correct,
    required this.total,
    required this.accuracyPct,
    required this.onDone,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final isPerfect = accuracyPct == 100;
    return Padding(
      padding: const EdgeInsets.all(AppDimens.paddingXl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(isPerfect ? '🏆' : '🎯', style: const TextStyle(fontSize: 48)),
          const SizedBox(height: 12),
          Text(
            isPerfect ? 'Perfect Score!' : 'Quiz Complete!',
            style: GoogleFonts.nunito(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$correct / $total correct · $accuracyPct% accuracy',
            style: GoogleFonts.nunito(
              fontSize: 15,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onDone,
              style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16)),
              child: const Text('DONE'),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16)),
              child: const Text('TRY AGAIN'),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _Question {
  final VocabularyWord word;
  final _QuestionType type;
  final String prompt;
  final List<String> choices;
  final String correctAnswer;

  const _Question({
    required this.word,
    required this.type,
    required this.prompt,
    required this.choices,
    required this.correctAnswer,
  });
}

class _QuizSpeakingCard extends StatefulWidget {
  final VocabularyWord word;
  final bool answered;
  final ValueChanged<bool> onCompleted;

  const _QuizSpeakingCard({
    required this.word,
    required this.answered,
    required this.onCompleted,
  });

  @override
  State<_QuizSpeakingCard> createState() => _QuizSpeakingCardState();
}

class _QuizSpeakingCardState extends State<_QuizSpeakingCard> {
  final SpeechService _speechService = SpeechService();
  bool _isListening = false;
  double _soundLevel = 0.0;
  SpeechMatchResult? _result;
  int _attempts = 0;
  String _lastPartial = '';

  @override
  void dispose() {
    _speechService.dispose();
    super.dispose();
  }

  void _startSpeaking() {
    if (widget.answered) return;
    setState(() {
      _isListening = true;
      _result = null;
      _lastPartial = '';
    });

    _speechService.startListening(
      onSoundLevel: (level) {
        if (mounted) setState(() => _soundLevel = level);
      },
      onResult: (spokenText) {
        if (mounted) {
          setState(() => _lastPartial = spokenText);
        }
      },
      targetJapanese: widget.word.japanese,
      targetKanji: widget.word.kanji,
      targetEnglish: widget.word.english,
    );

    // Wait for speech to finish, then evaluate
    Future.delayed(const Duration(seconds: 6), () {
      if (mounted) {
        _speechService.stopListening();
        final textToEvaluate = _lastPartial;
        final res = SpeechService.evaluateSpeech(
          textToEvaluate,
          targetJapanese: widget.word.japanese,
          targetKanji: widget.word.kanji,
          targetEnglish: widget.word.english,
        );
        setState(() {
          _isListening = false;
          _result = res;
          _attempts++;
        });
        // Only auto-advance if correct
        if (res.isMatch) {
          widget.onCompleted(true);
        }
      }
    });
  }

  void _retry() {
    setState(() {
      _result = null;
      _lastPartial = '';
    });
    _startSpeaking();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimens.radiusLg),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              widget.word.japanese,
              style: GoogleFonts.notoSansJp(
                fontSize: 40,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            if (widget.word.kanji != null) ...[
              const SizedBox(height: 4),
              Text(
                widget.word.kanji!,
                style: GoogleFonts.notoSansJp(
                  fontSize: 18,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              '"${widget.word.english}"',
              style: GoogleFonts.nunito(
                fontSize: 15,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 20),

            if (_result != null && !_result!.isMatch) ...[
              // Wrong answer feedback
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFE5E5),
                  borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                  border: Border.all(color: AppColors.primary, width: 1.5),
                ),
                child: Column(
                  children: [
                    Text(
                      _result!.feedback,
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    if (_result!.recognizedText.isNotEmpty)
                      Text(
                        'You said: "${_result!.recognizedText}"',
                        style: GoogleFonts.nunito(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    Text(
                      'Expected: "${widget.word.japanese}"',
                      style: GoogleFonts.nunito(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              // Try Again + Skip
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _retry,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text('Try Again${_attempts > 1 ? ' ($_attempts)' : ''}'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => widget.onCompleted(false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Skip →'),
                    ),
                  ),
                ],
              ),
            ] else ...[
              // Mic button
              GestureDetector(
                onTap: _isListening || widget.answered ? null : _startSpeaking,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isListening
                        ? AppColors.primary
                        : (_result?.isMatch == true ? AppColors.green : AppColors.secondary),
                    boxShadow: [
                      BoxShadow(
                        color: (_isListening ? AppColors.primary : AppColors.secondary)
                            .withValues(alpha: 0.4 + (_soundLevel * 0.4)),
                        blurRadius: 16 + (_soundLevel * 16),
                        spreadRadius: 2 + (_soundLevel * 8),
                      ),
                    ],
                  ),
                  child: Icon(
                    _isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _isListening
                    ? 'Listening... Speak now!'
                    : (_result?.isMatch == true ? _result!.feedback : 'Tap mic and speak out loud'),
                style: GoogleFonts.nunito(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _isListening ? AppColors.primary : AppColors.textSecondary,
                ),
              ),
              if (_isListening && _lastPartial.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  '"$_lastPartial"',
                  style: GoogleFonts.notoSansJp(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}


