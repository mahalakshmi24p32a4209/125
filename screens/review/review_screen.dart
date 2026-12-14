import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../models/user_progress.dart';
import '../../models/vocabulary_word.dart';
import '../../data/vocabulary_data.dart';
import '../flashcards/flashcard_screen.dart';
import '../quiz/quiz_screen.dart';

class ReviewScreen extends StatelessWidget {
  const ReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final due = state.getDueReviews();
    final difficult = state.getDifficultWords();

    // Get full word objects for due reviews
    final dueWords = due
        .map((p) => findWordById(p.wordId))
        .whereType<VocabularyWord>()
        .toList();

    final forgottenCount =
        due.where((p) => p.incorrectCount > 0 && p.status == 'learning').length;
    final hardCount = due.where((p) => p.status == 'review').length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Review'),
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppDimens.paddingLg),
        children: [
          // Review header card
          Container(
            padding: const EdgeInsets.all(AppDimens.paddingLg),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
              ),
              borderRadius: BorderRadius.circular(AppDimens.radiusLg),
              boxShadow: [
                BoxShadow(
                  color: AppColors.purple.withValues(alpha: 0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('🧠', style: TextStyle(fontSize: 32)),
                const SizedBox(height: 8),
                Text(
                  'Smart Review',
                  style: GoogleFonts.nunito(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  due.isEmpty
                      ? "You're all caught up! 🎉"
                      : 'You have ${due.length} words ready to review.',
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
                if (due.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _ReviewChip(
                        label: '🔴 $forgottenCount Forgotten',
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                      const SizedBox(width: 8),
                      _ReviewChip(
                        label: '🟡 $hardCount Hard',
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: dueWords.isNotEmpty
                          ? () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      FlashcardScreen(words: dueWords),
                                ),
                              )
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.purple,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        'START REVIEW',
                        style: GoogleFonts.nunito(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),

          // All caught up state
          if (due.isEmpty)
            Center(
              child: Column(
                children: [
                  const Text('✨', style: TextStyle(fontSize: 48)),
                  const SizedBox(height: 12),
                  Text(
                    "All caught up!",
                    style: GoogleFonts.nunito(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No words due for review right now.\nCheck back later!',
                    style: GoogleFonts.nunito(
                      fontSize: 15,
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),

          // Difficult words section
          if (difficult.isNotEmpty) ...[
            Text(
              'Words to Practice 🔴',
              style: GoogleFonts.nunito(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            ...difficult.take(5).map((p) {
              final word = findWordById(p.wordId);
              if (word == null) return const SizedBox.shrink();
              return _DifficultWordTile(word: word, progress: p);
            }),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  final words = difficult
                      .map((p) => findWordById(p.wordId))
                      .whereType<VocabularyWord>()
                      .toList();
                  if (words.isEmpty) return;
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => FlashcardScreen(words: words),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('PRACTICE THESE WORDS'),
              ),
            ),
          ],

          const SizedBox(height: 24),

          // Quick quiz button
          Container(
            padding: const EdgeInsets.all(AppDimens.paddingMd),
            decoration: BoxDecoration(
              color: AppColors.secondaryLight,
              borderRadius: BorderRadius.circular(AppDimens.radiusMd),
            ),
            child: Row(
              children: [
                const Text('🎯', style: TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Test yourself',
                        style: GoogleFonts.nunito(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.secondary,
                        ),
                      ),
                      Text(
                        'Take a quick quiz on all words',
                        style: GoogleFonts.nunito(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          QuizScreen(words: state.allWords, lessonId: null),
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Quiz',
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewChip extends StatelessWidget {
  final String label;
  final Color color;

  const _ReviewChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GoogleFonts.nunito(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _DifficultWordTile extends StatelessWidget {
  final VocabularyWord word;
  final WordProgress progress;

  const _DifficultWordTile({required this.word, required this.progress});

  @override
  Widget build(BuildContext context) {
    final difficulty = progress.incorrectCount > 2
        ? AppColors.primary
        : AppColors.yellow;
    final icon = progress.incorrectCount > 2 ? '🔴' : '🟡';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimens.radiusMd),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  word.japanese,
                  style: GoogleFonts.notoSansJp(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (word.kanji != null)
                  Text(
                    word.kanji!,
                    style: GoogleFonts.notoSansJp(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                Text(
                  word.english,
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${progress.incorrectCount}x wrong',
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: difficulty,
                ),
              ),
              Text(
                'Lesson ${word.lesson}',
                style: GoogleFonts.nunito(
                  fontSize: 11,
                  color: AppColors.textHint,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
