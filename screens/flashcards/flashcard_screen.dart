import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../models/vocabulary_word.dart';
import '../../services/spaced_repetition_service.dart';
import '../../providers/tts_provider.dart';

class FlashcardScreen extends StatefulWidget {
  final List<VocabularyWord> words;

  const FlashcardScreen({super.key, required this.words});

  @override
  State<FlashcardScreen> createState() => _FlashcardScreenState();
}

class _FlashcardScreenState extends State<FlashcardScreen>
    with SingleTickerProviderStateMixin {
  late List<VocabularyWord> _deck;
  int _currentIdx = 0;
  bool _isRevealed = false;
  int _easy = 0, _hard = 0, _forgot = 0;

  late AnimationController _flipController;
  late Animation<double> _flipAnim;

  @override
  void initState() {
    super.initState();
    _deck = List.from(widget.words)..shuffle();

    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _flipAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _flipController.dispose();
    super.dispose();
  }

  void _toggleReveal() {
    if (_isRevealed) return;
    setState(() => _isRevealed = true);
    _flipController.forward();
  }

  Future<void> _rate(SRQuality quality) async {
    final state = context.read<AppState>();
    await state.recordWordAnswer(_deck[_currentIdx].id, quality);

    switch (quality) {
      case SRQuality.easy:
        _easy++;
        break;
      case SRQuality.hard:
        _hard++;
        break;
      case SRQuality.forgot:
        _forgot++;
        break;
    }

    if (_currentIdx >= _deck.length - 1) {
      _showSummary();
      return;
    }

    setState(() {
      _currentIdx++;
      _isRevealed = false;
    });
    _flipController.reset();
  }

  void _showSummary() {
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => _SummarySheet(
        easy: _easy,
        hard: _hard,
        forgot: _forgot,
        total: _deck.length,
        onDone: () => Navigator.of(context)
          ..pop()
          ..pop(),
        onRetry: () {
          Navigator.of(context).pop();
          setState(() {
            _deck.shuffle();
            _currentIdx = 0;
            _easy = _hard = _forgot = 0;
            _isRevealed = false;
          });
          _flipController.reset();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final word = _deck[_currentIdx];
    final progress = (_currentIdx + 1) / _deck.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Flashcards'),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Text(
                '${_currentIdx + 1} / ${_deck.length}',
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
          padding: const EdgeInsets.all(AppDimens.paddingLg),
          child: Column(
            children: [
              // Progress
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: AppColors.surfaceVariant,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              ),
              const SizedBox(height: 24),

              // Card
              Expanded(
                child: GestureDetector(
                  onTap: _toggleReveal,
                  child: AnimatedBuilder(
                    animation: _flipAnim,
                    builder: (context, child) {
                      return _FlashCard(
                        word: word,
                        isRevealed: _isRevealed,
                      );
                    },
                  ),
                ),
              ),

              const SizedBox(height: 24),

              if (!_isRevealed)
                Column(
                  children: [
                    Text(
                      'Tap the card to reveal',
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        color: AppColors.textHint,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _toggleReveal,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: const Text('REVEAL'),
                      ),
                    ),
                  ],
                )
              else
                _RatingRow(onRate: _rate),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _FlashCard extends StatelessWidget {
  final VocabularyWord word;
  final bool isRevealed;

  const _FlashCard({required this.word, required this.isRevealed});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isRevealed
              ? [Colors.white, const Color(0xFFF0F4FF)]
              : [Colors.white, const Color(0xFFFFF5F5)],
        ),
        borderRadius: BorderRadius.circular(AppDimens.radiusXl),
        boxShadow: [
          BoxShadow(
            color: isRevealed
                ? AppColors.secondary.withValues(alpha: 0.15)
                : AppColors.primary.withValues(alpha: 0.15),
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
        ],
        border: Border.all(
          color: isRevealed
              ? AppColors.secondary.withValues(alpha: 0.3)
              : AppColors.primary.withValues(alpha: 0.2),
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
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
            const SizedBox(height: 24),

            Text(
              word.japanese,
              style: GoogleFonts.notoSansJp(
                fontSize: 56,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),

            if (word.kanji != null) ...[
              const SizedBox(height: 8),
              Text(
                word.kanji!,
                style: GoogleFonts.notoSansJp(
                  fontSize: 28,
                  color: AppColors.textSecondary,
                ),
              ),
            ],

            const SizedBox(height: 16),
            _TtsBtn(word: word),

            if (isRevealed) ...[
              const SizedBox(height: 24),
              Container(
                width: 80,
                height: 2,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.secondary.withValues(alpha: 0.0),
                      AppColors.secondary,
                      AppColors.secondary.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                word.english,
                style: GoogleFonts.nunito(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
            ] else ...[
              const SizedBox(height: 24),
              Text(
                'TAP TO REVEAL',
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textHint,
                  letterSpacing: 2,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TtsBtn extends StatelessWidget {
  final VocabularyWord word;

  const _TtsBtn({required this.word});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: () {
        try {
          context.read<TtsProvider>().speak(word.japanese);
        } catch (_) {}
      },
      icon: const Icon(Icons.volume_up_rounded, size: 16),
      label: const Text('Listen'),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.secondaryLight,
        foregroundColor: AppColors.secondary,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(50),
        ),
        textStyle: GoogleFonts.nunito(
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _RatingRow extends StatelessWidget {
  final Future<void> Function(SRQuality) onRate;

  const _RatingRow({required this.onRate});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _RatingButton(
          label: '❌ Forgot',
          color: AppColors.primary,
          bgColor: AppColors.primaryLight,
          onTap: () => onRate(SRQuality.forgot),
        ),
        const SizedBox(width: 8),
        _RatingButton(
          label: '🟡 Hard',
          color: AppColors.yellow,
          bgColor: AppColors.yellowLight,
          onTap: () => onRate(SRQuality.hard),
        ),
        const SizedBox(width: 8),
        _RatingButton(
          label: '🟢 Easy',
          color: AppColors.green,
          bgColor: AppColors.greenLight,
          onTap: () => onRate(SRQuality.easy),
        ),
      ],
    );
  }
}

class _RatingButton extends StatelessWidget {
  final String label;
  final Color color, bgColor;
  final VoidCallback onTap;

  const _RatingButton({
    required this.label,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(AppDimens.radiusMd),
            border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
          ),
          child: Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: color,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

class _SummarySheet extends StatelessWidget {
  final int easy, hard, forgot, total;
  final VoidCallback onDone, onRetry;

  const _SummarySheet({
    required this.easy,
    required this.hard,
    required this.forgot,
    required this.total,
    required this.onDone,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppDimens.paddingXl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('✅', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 12),
          Text(
            'Session Complete!',
            style: GoogleFonts.nunito(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _SummaryChip(label: 'Easy', value: easy, color: AppColors.green),
              _SummaryChip(label: 'Hard', value: hard, color: AppColors.yellow),
              _SummaryChip(
                  label: 'Forgot', value: forgot, color: AppColors.primary),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onDone,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('DONE'),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('RETRY'),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _SummaryChip(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$value',
          style: GoogleFonts.nunito(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.nunito(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
