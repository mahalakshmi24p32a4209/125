import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../models/lesson.dart';
import '../../models/vocabulary_word.dart';
import '../../data/vocabulary_data.dart';
import '../../services/spaced_repetition_service.dart';
import '../../utils/constants.dart';
import '../../providers/tts_provider.dart';
import '../../services/speech_service.dart';
import 'lesson_complete_screen.dart';

/// Drives the full interactive lesson session.
/// Interactive step flow per word: Show → Choose EN → Choose JP → Listen & Select → Speak Practice
class LessonSessionScreen extends StatefulWidget {
  final Lesson lesson;
  /// Word index to resume from (0-based). Pass wordsCompleted from LessonProgress.
  final int startWordIndex;

  const LessonSessionScreen({
    super.key,
    required this.lesson,
    this.startWordIndex = 0,
  });

  @override
  State<LessonSessionScreen> createState() => _LessonSessionScreenState();
}

enum _SessionStep { showWord, chooseEnglish, chooseJapanese, listenAndSelect, speakingPractice }

class _LessonSessionScreenState extends State<LessonSessionScreen>
    with TickerProviderStateMixin {
  late List<VocabularyWord> _words;
  late List<_SessionItem> _queue;
  int _currentIdx = 0;
  int _correctCount = 0;
  int _totalAnswered = 0;
  bool _showingFeedback = false;
  bool? _lastCorrect;
  String? _selectedAnswer;
  String? _correctAnswer;
  late List<String> _choices;

  late AnimationController _cardController;
  late Animation<double> _cardFade;
  late Animation<Offset> _cardSlide;

  late AnimationController _feedbackController;
  late Animation<double> _feedbackScale;

  @override
  void initState() {
    super.initState();
    _words = getWordsForLesson(widget.lesson.id);
    _buildQueue();

    // Resume from where the user left off
    const int stepsPerWord = 5; // showWord + 4 practice steps
    final resumeIdx = (widget.startWordIndex * stepsPerWord)
        .clamp(0, _queue.isNotEmpty ? _queue.length - 1 : 0);
    _currentIdx = resumeIdx;

    _buildChoices();

    _cardController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _cardFade = CurvedAnimation(parent: _cardController, curve: Curves.easeOut);
    _cardSlide = Tween<Offset>(
      begin: const Offset(0.1, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _cardController,
      curve: Curves.easeOutCubic,
    ));
    _cardController.forward();

    _feedbackController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _feedbackScale = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _feedbackController, curve: Curves.elasticOut),
    );

    _autoPlayAudioIfNeeded();
  }

  void _autoPlayAudioIfNeeded() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_currentIdx < _queue.length) {
        final item = _queue[_currentIdx];
        if (item.step == _SessionStep.showWord || item.step == _SessionStep.listenAndSelect) {
          try {
            context.read<TtsProvider>().speak(item.word.japanese);
          } catch (_) {}
        }
      }
    });
  }

  void _buildQueue() {
    final rng = Random();
    final items = <_SessionItem>[];
    for (final word in _words) {
      // Show word first
      items.add(_SessionItem(word: word, step: _SessionStep.showWord));
      // Then interactive practice steps
      final steps = [
        _SessionItem(word: word, step: _SessionStep.chooseEnglish),
        _SessionItem(word: word, step: _SessionStep.chooseJapanese),
        _SessionItem(word: word, step: _SessionStep.listenAndSelect),
        _SessionItem(word: word, step: _SessionStep.speakingPractice),
      ];
      steps.shuffle(rng);
      items.addAll(steps);
    }
    _queue = items;
  }

  void _buildChoices() {
    if (_currentIdx >= _queue.length) return;
    final item = _queue[_currentIdx];

    if (item.step == _SessionStep.showWord || item.step == _SessionStep.speakingPractice) {
      _choices = [];
      return;
    }

    final rng = Random();
    final others = getOtherWords(item.word.id, count: 3);

    if (item.step == _SessionStep.chooseEnglish || item.step == _SessionStep.listenAndSelect) {
      _choices = [item.word.english, ...others.map((w) => w.english)];
      _correctAnswer = item.word.english;
    } else {
      _choices = [item.word.japanese, ...others.map((w) => w.japanese)];
      _correctAnswer = item.word.japanese;
    }

    _choices.shuffle(rng);
  }


  void _onGotIt() async {
    final state = context.read<AppState>();
    final item = _queue[_currentIdx];
    await state.completeLessonWord(widget.lesson.id, item.word.id);
    _advance();
  }

  void _onAnswer(String answer) async {
    if (_showingFeedback) return;
    final correct = answer == _correctAnswer;
    final state = context.read<AppState>();
    final item = _queue[_currentIdx];

    setState(() {
      _selectedAnswer = answer;
      _lastCorrect = correct;
      _showingFeedback = true;
      _totalAnswered++;
      if (correct) _correctCount++;
    });

    _feedbackController.forward(from: 0);

    if (correct) {
      await state.recordWordAnswer(item.word.id, SRQuality.easy);
    } else {
      await state.recordWordAnswer(item.word.id, SRQuality.hard);
    }

    await Future.delayed(const Duration(milliseconds: 1200));
    if (mounted) _advance();
  }

  void _advance() {
    if (_currentIdx >= _queue.length - 1) {
      _finish();
      return;
    }
    setState(() {
      _currentIdx++;
      _showingFeedback = false;
      _selectedAnswer = null;
      _correctAnswer = null;
    });
    _buildChoices();
    _cardController.forward(from: 0);
    _autoPlayAudioIfNeeded();
  }

  void _finish() async {
    final state = context.read<AppState>();
    final accuracyPct =
        _totalAnswered > 0 ? (_correctCount * 100 ~/ _totalAnswered) : 0;
    await state.completeLesson(widget.lesson.id, accuracyPct);

    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => LessonCompleteScreen(
            lesson: widget.lesson,
            totalWords: _words.length,
            correctCount: _correctCount,
            totalAnswered: _totalAnswered,
            accuracyPct: accuracyPct,
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    _cardController.dispose();
    _feedbackController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_currentIdx >= _queue.length) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final item = _queue[_currentIdx];
    final progress = (_currentIdx + 1) / _queue.length;

    Widget bodyWidget;
    if (item.step == _SessionStep.showWord) {
      bodyWidget = _ShowWordView(
        word: item.word,
        onGotIt: _onGotIt,
      );
    } else if (item.step == _SessionStep.speakingPractice) {
      bodyWidget = _SpeakingPracticeView(
        word: item.word,
        onCompleted: (success) {
          if (success) {
            _totalAnswered++;
            _correctCount++;
          }
          _advance();
        },
      );
    } else {
      bodyWidget = _QuizView(
        item: item,
        choices: _choices,
        selectedAnswer: _selectedAnswer,
        correctAnswer: _correctAnswer,
        showingFeedback: _showingFeedback,
        lastCorrect: _lastCorrect,
        feedbackScale: _feedbackScale,
        onAnswer: _onAnswer,
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(context, progress),
            Expanded(
              child: SlideTransition(
                position: _cardSlide,
                child: FadeTransition(
                  opacity: _cardFade,
                  child: bodyWidget,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildTopBar(BuildContext context, double progress) {
    return Padding(
      padding: const EdgeInsets.all(AppDimens.paddingMd),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: () => Navigator.of(context).pop(),
            color: AppColors.textSecondary,
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: AppColors.surfaceVariant,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${_currentIdx + 1}/${_queue.length}',
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Show Word View ─────────────────────────────────────────────────────────────
class _ShowWordView extends StatelessWidget {
  final VocabularyWord word;
  final VoidCallback onGotIt;

  const _ShowWordView({required this.word, required this.onGotIt});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDimens.paddingLg),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: MediaQuery.of(context).size.height -
              MediaQuery.of(context).padding.top -
              MediaQuery.of(context).padding.bottom -
              100,
        ),
        child: IntrinsicHeight(
          child: Column(
            children: [
              const Spacer(),
              _VocabCard(word: word, showEnglish: true),
              const Spacer(),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: onGotIt,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: const Text('GOT IT →'),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Quiz View ─────────────────────────────────────────────────────────────────
class _QuizView extends StatelessWidget {
  final _SessionItem item;
  final List<String> choices;
  final String? selectedAnswer, correctAnswer;
  final bool showingFeedback;
  final bool? lastCorrect;
  final Animation<double> feedbackScale;
  final void Function(String) onAnswer;

  const _QuizView({
    required this.item,
    required this.choices,
    required this.selectedAnswer,
    required this.correctAnswer,
    required this.showingFeedback,
    required this.lastCorrect,
    required this.feedbackScale,
    required this.onAnswer,
  });

  @override
  Widget build(BuildContext context) {
    final isEnglishQuestion = item.step == _SessionStep.chooseEnglish;
    final isListeningQuestion = item.step == _SessionStep.listenAndSelect;

    String promptTitle;
    if (isListeningQuestion) {
      promptTitle = '🔊 Listen & Select Meaning';
    } else if (isEnglishQuestion) {
      promptTitle = 'What does this mean?';
    } else {
      promptTitle = 'How do you say:';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimens.paddingLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          // Question prompt
          Text(
            promptTitle,
            style: GoogleFonts.nunito(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),

          // The word being asked about
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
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
                if (isListeningQuestion) ...[
                  ElevatedButton.icon(
                    onPressed: () {
                      try {
                        context.read<TtsProvider>().speak(item.word.japanese);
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
                    showingFeedback ? item.word.japanese : '🔊 (Audio Playing)',
                    style: GoogleFonts.notoSansJp(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ] else if (isEnglishQuestion) ...[
                  Text(
                    item.word.japanese,
                    style: GoogleFonts.notoSansJp(
                      fontSize: 40,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (item.word.kanji != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      item.word.kanji!,
                      style: GoogleFonts.notoSansJp(
                        fontSize: 20,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ] else
                  Text(
                    '"${item.word.english}"',
                    style: GoogleFonts.nunito(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Choices
          Expanded(
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 2.2,
              ),
              itemCount: choices.length,
              itemBuilder: (context, i) {
                final choice = choices[i];
                final isSelected = choice == selectedAnswer;
                final isCorrect = choice == correctAnswer;

                Color bg = Colors.white;
                Color border = AppColors.surfaceVariant;
                Color text = AppColors.textPrimary;

                if (showingFeedback) {
                  if (isCorrect) {
                    bg = AppColors.greenLight;
                    border = AppColors.green;
                    text = AppColors.green;
                  } else if (isSelected && !isCorrect) {
                    bg = const Color(0xFFFFE5E5);
                    border = AppColors.primary;
                    text = AppColors.primary;
                  }
                } else if (isSelected) {
                  bg = AppColors.secondaryLight;
                  border = AppColors.secondary;
                  text = AppColors.secondary;
                }

                return GestureDetector(
                  onTap: showingFeedback ? null : () => onAnswer(choice),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                      border: Border.all(color: border, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          choice,
                          style: isEnglishQuestion
                              ? GoogleFonts.nunito(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: text,
                                )
                              : GoogleFonts.notoSansJp(
                                  fontSize: 18,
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

          // Feedback banner — shown below the grid, no extra height when hidden
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            child: showingFeedback
                ? Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 8),
                    child: ScaleTransition(
                      scale: feedbackScale,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: lastCorrect! ? AppColors.greenLight : const Color(0xFFFFE5E5),
                          borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                          border: Border.all(
                            color: lastCorrect! ? AppColors.green : AppColors.primary,
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(
                              lastCorrect! ? '✨' : '💡',
                              style: const TextStyle(fontSize: 22),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    lastCorrect! ? 'Correct!' : 'Not quite!',
                                    style: GoogleFonts.nunito(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: lastCorrect!
                                          ? AppColors.green
                                          : AppColors.primary,
                                    ),
                                  ),
                                  if (!lastCorrect!)
                                    Text(
                                      'Answer: $correctAnswer',
                                      style: GoogleFonts.nunito(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (lastCorrect!)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.green,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '+${AppConstants.xpCorrectAnswer} XP',
                                  style: GoogleFonts.nunito(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  )
                : const SizedBox(height: 8),
          ),
        ],
      ),
    );
  }
}

// ── Vocabulary Card ────────────────────────────────────────────────────────────
class _VocabCard extends StatelessWidget {
  final VocabularyWord word;
  final bool showEnglish;

  const _VocabCard({required this.word, this.showEnglish = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFFFF5F5)],
        ),
        borderRadius: BorderRadius.circular(AppDimens.radiusXl),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.1),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.15),
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Lesson ${word.lesson}',
              style: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 16),

          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              word.japanese,
              style: GoogleFonts.notoSansJp(
                fontSize: 44,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),

          if (word.kanji != null) ...[
            const SizedBox(height: 6),
            Text(
              word.kanji!,
              style: GoogleFonts.notoSansJp(
                fontSize: 22,
                color: AppColors.textSecondary,
              ),
            ),
          ],

          const SizedBox(height: 16),

          // TTS button
          _TtsButton(word: word),

          if (showEnglish) ...[
            const SizedBox(height: 16),
            Container(
              width: 60,
              height: 1,
              color: AppColors.surfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              word.english,
              style: GoogleFonts.nunito(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TtsButton extends StatelessWidget {
  final VocabularyWord word;

  const _TtsButton({required this.word});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: () {
        try {
          final tts = context.read<TtsProvider>();
          tts.speak(word.japanese);
        } catch (_) {}
      },
      icon: const Icon(Icons.volume_up_rounded, size: 18),
      label: const Text('Listen'),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.secondaryLight,
        foregroundColor: AppColors.secondary,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(50),
        ),
        textStyle: GoogleFonts.nunito(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SessionItem {
  final VocabularyWord word;
  final _SessionStep step;

  const _SessionItem({required this.word, required this.step});
}

class _SpeakingPracticeView extends StatefulWidget {
  final VocabularyWord word;
  final ValueChanged<bool> onCompleted;

  const _SpeakingPracticeView({
    required this.word,
    required this.onCompleted,
  });

  @override
  State<_SpeakingPracticeView> createState() => _SpeakingPracticeViewState();
}

class _SpeakingPracticeViewState extends State<_SpeakingPracticeView> {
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
          // Store the latest partial result but don't evaluate yet
          setState(() => _lastPartial = spokenText);
        }
      },
      targetJapanese: widget.word.japanese,
      targetKanji: widget.word.kanji,
      targetEnglish: widget.word.english,
    );

    // Wait for speech to finish, then evaluate the final text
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
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDimens.paddingLg),
      child: Column(
        children: [
          Text(
            '🗣️ Speaking Practice',
            style: GoogleFonts.nunito(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Say the word out loud in Japanese',
            style: GoogleFonts.nunito(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 24),

          // Main target word card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppDimens.radiusLg),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
            ),
            child: Column(
              children: [
                Text(
                  widget.word.japanese,
                  style: GoogleFonts.notoSansJp(
                    fontSize: 44,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (widget.word.kanji != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    widget.word.kanji!,
                    style: GoogleFonts.notoSansJp(
                      fontSize: 22,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Text(
                  '"${widget.word.english}"',
                  style: GoogleFonts.nunito(
                    fontSize: 16,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                _TtsButton(word: widget.word),
              ],
            ),
          ),

          const SizedBox(height: 32),

          // Speech Feedback & Buttons
          if (_result != null) ...[
            // Feedback banner
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _result!.isMatch ? AppColors.greenLight : const Color(0xFFFFE5E5),
                borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                border: Border.all(
                  color: _result!.isMatch ? AppColors.green : AppColors.primary,
                  width: 1.5,
                ),
              ),
              child: Row(
                children: [
                  Text(_result!.isMatch ? '✨' : '💡', style: const TextStyle(fontSize: 28)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _result!.feedback,
                          style: GoogleFonts.nunito(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: _result!.isMatch ? AppColors.green : AppColors.primary,
                          ),
                        ),
                        if (_result!.recognizedText.isNotEmpty)
                          Text(
                            'You said: "${_result!.recognizedText}"',
                            style: GoogleFonts.nunito(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        if (!_result!.isMatch)
                          Text(
                            'Expected: "${widget.word.japanese}"',
                            style: GoogleFonts.nunito(fontSize: 12, color: AppColors.textSecondary),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (_result!.isMatch) ...[
              // CORRECT: Show Next button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => widget.onCompleted(true),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: AppColors.green,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text('NEXT →'),
                ),
              ),
            ] else ...[
              // WRONG: Show Try Again + Skip
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _retry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text('TRY AGAIN${_attempts > 0 ? ' (Attempt ${_attempts + 1})' : ''}'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => widget.onCompleted(false),
                  child: Text(
                    'Skip this word →',
                    style: GoogleFonts.nunito(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ],
          ] else ...[
            // Mic button
            GestureDetector(
              onTap: _isListening ? null : _startSpeaking,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isListening ? AppColors.primary : AppColors.secondary,
                  boxShadow: [
                    BoxShadow(
                      color: (_isListening ? AppColors.primary : AppColors.secondary)
                          .withValues(alpha: 0.4 + (_soundLevel * 0.4)),
                      blurRadius: 20 + (_soundLevel * 20),
                      spreadRadius: 4 + (_soundLevel * 10),
                    ),
                  ],
                ),
                child: Icon(
                  _isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
                  color: Colors.white,
                  size: 44,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _isListening
                  ? 'Listening... Speak clearly now!'
                  : 'Tap mic to speak',
              style: GoogleFonts.nunito(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: _isListening ? AppColors.primary : AppColors.textSecondary,
              ),
            ),
            if (_isListening && _lastPartial.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '"$_lastPartial"',
                style: GoogleFonts.notoSansJp(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: AppColors.secondary,
                ),
              ),
            ],
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}






