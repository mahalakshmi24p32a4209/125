import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';
import '../../models/lesson.dart';
import '../../utils/constants.dart';
import '../quiz/quiz_screen.dart';
import '../../data/vocabulary_data.dart';


class LessonCompleteScreen extends StatefulWidget {
  final Lesson lesson;
  final int totalWords;
  final int correctCount;
  final int totalAnswered;
  final int accuracyPct;

  const LessonCompleteScreen({
    super.key,
    required this.lesson,
    required this.totalWords,
    required this.correctCount,
    required this.totalAnswered,
    required this.accuracyPct,
  });

  @override
  State<LessonCompleteScreen> createState() => _LessonCompleteScreenState();
}

class _LessonCompleteScreenState extends State<LessonCompleteScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fade;
  late Animation<double> _scale;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _scale = Tween<double>(begin: 0.7, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPerfect = widget.accuracyPct == 100;
    final xpEarned = AppConstants.xpLessonComplete +
        (isPerfect ? AppConstants.xpPerfectLesson : 0);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFEBEB), Color(0xFFF9F8F6), Color(0xFFEEF1FF)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppDimens.paddingXl),
            child: Column(
              children: [
                const Spacer(),

                // Big celebration
                ScaleTransition(
                  scale: _scale,
                  child: FadeTransition(
                    opacity: _fade,
                    child: Column(
                      children: [
                        Text(
                          isPerfect ? '🏆' : '🎉',
                          style: const TextStyle(fontSize: 80),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          isPerfect ? 'PERFECT!' : 'Lesson Complete!',
                          style: GoogleFonts.nunito(
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Lesson ${widget.lesson.id} · ${widget.lesson.title}',
                          style: GoogleFonts.nunito(
                            fontSize: 16,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        if (isPerfect) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Amazing memory!',
                            style: GoogleFonts.nunito(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.yellow,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 40),

                // Stats grid
                SlideTransition(
                  position: _slide,
                  child: FadeTransition(
                    opacity: _fade,
                    child: Row(
                      children: [
                        _StatBox(
                          icon: '📝',
                          value: '${widget.totalWords} / ${widget.totalWords}',
                          label: 'Words',
                          color: AppColors.secondary,
                        ),
                        const SizedBox(width: 12),
                        _StatBox(
                          icon: '🎯',
                          value: '${widget.accuracyPct}%',
                          label: 'Accuracy',
                          color: widget.accuracyPct >= 80
                              ? AppColors.green
                              : AppColors.yellow,
                        ),
                        const SizedBox(width: 12),
                        _StatBox(
                          icon: '⭐',
                          value: '+$xpEarned',
                          label: 'XP',
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),

                const Spacer(),

                // Keep going message
                FadeTransition(
                  opacity: _fade,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                    ),
                    child: Row(
                      children: [
                        const Text('🔥', style: TextStyle(fontSize: 24)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Keep going! Your streak is building.',
                            style: GoogleFonts.nunito(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Buttons
                SlideTransition(
                  position: _slide,
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            final words = getWordsForLesson(widget.lesson.id);
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                builder: (_) => QuizScreen(
                                  words: words,
                                  lessonId: widget.lesson.id,
                                ),
                              ),
                            );
                          },
                          icon: const Text('🎯', style: TextStyle(fontSize: 20)),
                          label: Text(
                            'TAKE LESSON QUIZ',
                            style: GoogleFonts.nunito(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.of(context).popUntil(
                              (route) => route.isFirst,
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            side: const BorderSide(color: AppColors.primary, width: 2),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: Text(
                            'CONTINUE TO HOME →',
                            style: GoogleFonts.nunito(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String icon, value, label;
  final Color color;

  const _StatBox({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppDimens.radiusMd),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(icon, style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 6),
            Text(
              value,
              style: GoogleFonts.nunito(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.nunito(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
