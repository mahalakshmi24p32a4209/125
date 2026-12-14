import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../models/lesson.dart';
import '../lesson/lesson_intro_screen.dart';
import '../quiz/quiz_screen.dart';
import '../../data/vocabulary_data.dart';

class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Learn'),
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppDimens.paddingLg),
        children: [
          Text(
            'Your Japanese Journey',
            style: GoogleFonts.nunito(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '🌱 Beginner',
            style: GoogleFonts.nunito(
              fontSize: 15,
              color: AppColors.green,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 24),
          ...state.allLessons.asMap().entries.map((entry) {
            final lesson = entry.value;
            final lp = state.lessonProgress[lesson.id];
            final isUnlocked = lp?.isUnlocked ?? false;
            final isCompleted = lp?.isCompleted ?? false;
            final wordsCompleted = lp?.wordsCompleted ?? 0;
            final isLast = entry.key == state.allLessons.length - 1;

            return Column(
              children: [
                _LessonCard(
                  lesson: lesson,
                  isUnlocked: isUnlocked,
                  isCompleted: isCompleted,
                  wordsCompleted: wordsCompleted,
                  onTap: isUnlocked
                      ? () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => LessonIntroScreen(lesson: lesson),
                            ),
                          )
                      : null,
                ),

                if (!isLast) ...[
                  const SizedBox(height: 8),
                  Center(
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: isUnlocked
                          ? AppColors.green
                          : AppColors.textHint,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _LessonCard extends StatelessWidget {
  final Lesson lesson;
  final bool isUnlocked, isCompleted;
  final int wordsCompleted;
  final VoidCallback? onTap;

  const _LessonCard({
    required this.lesson,
    required this.isUnlocked,
    required this.isCompleted,
    required this.wordsCompleted,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fraction =
        lesson.wordCount > 0 ? wordsCompleted / lesson.wordCount : 0.0;
    final pct = (fraction * 100).round();

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        color: isUnlocked ? Colors.white : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppDimens.radiusLg),
        boxShadow: isUnlocked
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.07),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ]
            : [],
        border: isCompleted
            ? Border.all(color: AppColors.green, width: 2)
            : null,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimens.radiusLg),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: isCompleted
                          ? AppColors.greenLight
                          : isUnlocked
                              ? AppColors.primaryLight
                              : AppColors.surfaceVariant,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        isCompleted ? '✅' : isUnlocked ? lesson.emoji : '🔒',
                        style: const TextStyle(fontSize: 28),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Lesson ${lesson.id}',
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isUnlocked
                                ? AppColors.primary
                                : AppColors.textHint,
                          ),
                        ),
                        Text(
                          lesson.title,
                          style: GoogleFonts.nunito(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: isUnlocked
                                ? AppColors.textPrimary
                                : AppColors.textHint,
                          ),
                        ),
                        Text(
                          lesson.subtitle,
                          style: GoogleFonts.nunito(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isUnlocked) ...[
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Take Lesson Quiz',
                          onPressed: () {
                            final words = getWordsForLesson(lesson.id);
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => QuizScreen(
                                  words: words,
                                  lessonId: lesson.id,
                                ),
                              ),
                            );
                          },
                          icon: const Text('🎯', style: TextStyle(fontSize: 20)),
                        ),
                        const SizedBox(width: 4),
                        ElevatedButton(
                          onPressed: onTap,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isCompleted
                                ? AppColors.green
                                : AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            elevation: 0,
                          ),
                          child: Text(
                            isCompleted
                                ? 'Review'
                                : wordsCompleted > 0
                                    ? 'Continue'
                                    : 'Start',
                            style: GoogleFonts.nunito(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),

              if (isUnlocked) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: fraction,
                          minHeight: 7,
                          backgroundColor: AppColors.surfaceVariant,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            isCompleted ? AppColors.green : AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '$pct%',
                      style: GoogleFonts.nunito(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: isCompleted
                            ? AppColors.green
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '$wordsCompleted / ${lesson.wordCount} words',
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              if (!isUnlocked)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    'Complete the previous lesson to unlock',
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      color: AppColors.textHint,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
