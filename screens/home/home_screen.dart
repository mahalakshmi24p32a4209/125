import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../models/lesson.dart';
import '../lesson/lesson_intro_screen.dart';
import '../quiz/quiz_screen.dart';
import '../review/review_screen.dart';
import '../flashcards/flashcard_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final up = state.userProgress;
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
            ? 'Good afternoon'
            : 'Good evening';

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App bar
          SliverAppBar(
            expandedHeight: 0,
            floating: true,
            pinned: false,
            backgroundColor: AppColors.background,
            title: Row(
              children: [
                const Text('🇯🇵', style: TextStyle(fontSize: 24)),
                const SizedBox(width: 8),
                Text(
                  'Nihongo Quest',
                  style: GoogleFonts.nunito(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => Navigator.of(context).pushNamed('/settings'),
                color: AppColors.textSecondary,
              ),
            ],
          ),

          SliverPadding(
            padding: const EdgeInsets.all(AppDimens.paddingLg),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Greeting
                Text(
                  '$greeting! 👋',
                  style: GoogleFonts.nunito(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Ready to learn Japanese?',
                  style: GoogleFonts.nunito(
                    fontSize: 16,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 24),

                // Stats row
                _StatsRow(up: up, state: state),
                const SizedBox(height: 24),

                // Continue learning card
                _ContinueLearningCard(state: state),
                const SizedBox(height: 20),

                // Daily goal
                _DailyGoalCard(up: up),
                const SizedBox(height: 20),

                // Quick practice
                _QuickPracticeCard(state: state),
                const SizedBox(height: 20),

                // Lesson journey
                _LessonJourney(state: state),
                const SizedBox(height: 32),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Stats Row ─────────────────────────────────────────────────────────────────
class _StatsRow extends StatelessWidget {
  final dynamic up;
  final AppState state;

  const _StatsRow({required this.up, required this.state});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StatChip(
          icon: '🔥',
          value: '${up.streakDays}',
          label: 'Streak',
          color: AppColors.yellow,
          bgColor: AppColors.yellowLight,
        ),
        const SizedBox(width: 10),
        _StatChip(
          icon: '⭐',
          value: '${up.xp}',
          label: 'XP',
          color: AppColors.secondary,
          bgColor: AppColors.secondaryLight,
        ),
        const SizedBox(width: 10),
        _StatChip(
          icon: '🏆',
          value: 'Lv.${up.level}',
          label: 'Level',
          color: AppColors.purple,
          bgColor: AppColors.purpleLight,
        ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  final String icon, value, label;
  final Color color, bgColor;

  const _StatChip({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(AppDimens.radiusMd),
        ),
        child: Column(
          children: [
            Text(icon, style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 4),
            Text(
              value,
              style: GoogleFonts.nunito(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.nunito(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Continue Learning Card ─────────────────────────────────────────────────────
class _ContinueLearningCard extends StatelessWidget {
  final AppState state;

  const _ContinueLearningCard({required this.state});

  @override
  Widget build(BuildContext context) {
    // Find the first incomplete/unlocked lesson
    final lessonProgress = state.lessonProgress;
    final lessons = state.allLessons;

    Lesson? targetLesson;
    LessonProgress? targetLP;

    for (final lesson in lessons) {
      final lp = lessonProgress[lesson.id];
      if (lp != null && lp.isUnlocked) {
        targetLesson = lesson;
        targetLP = lp;
        if (!lp.isCompleted) break;
      }
    }

    if (targetLesson == null) {
      return const SizedBox.shrink();
    }

    final total = targetLesson.wordCount;
    final completed = targetLP!.wordsCompleted.clamp(0, total);
    final fraction = total > 0 ? completed / total : 0.0;

    return Container(
      padding: const EdgeInsets.all(AppDimens.paddingLg),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary,
            AppColors.primary.withValues(alpha: 0.8),
            const Color(0xFFFF6B6B),
          ],
        ),
        borderRadius: BorderRadius.circular(AppDimens.radiusLg),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(targetLesson.emoji,
                  style: const TextStyle(fontSize: 28)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Continue Learning',
                      style: GoogleFonts.nunito(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                    Text(
                      'Lesson ${targetLesson.id}',
                      style: GoogleFonts.nunito(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      targetLesson.title,
                      style: GoogleFonts.nunito(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.3),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$completed / $total words',
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
              Text(
                '${(fraction * 100).round()}%',
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      LessonIntroScreen(lesson: targetLesson!),
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              child: Text(
                targetLP.isCompleted ? 'PRACTICE AGAIN' : 'CONTINUE',
                style: GoogleFonts.nunito(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Daily Goal Card ────────────────────────────────────────────────────────────
class _DailyGoalCard extends StatelessWidget {
  final dynamic up;

  const _DailyGoalCard({required this.up});

  @override
  Widget build(BuildContext context) {
    final done = up.wordsStudiedToday as int;
    final goal = up.dailyGoal as int;
    final fraction = (done / goal).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(AppDimens.paddingLg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimens.radiusMd),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('🎯', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Text(
                "Today's Goal",
                style: GoogleFonts.nunito(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              if (up.dailyGoalCompletedToday as bool)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.greenLight,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle,
                          color: AppColors.green, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        'Done!',
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.green,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 10,
              backgroundColor: AppColors.surfaceVariant,
              valueColor: AlwaysStoppedAnimation<Color>(
                fraction >= 1.0 ? AppColors.green : AppColors.secondary,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$done / $goal words',
            style: GoogleFonts.nunito(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Quick Practice ────────────────────────────────────────────────────────────
class _QuickPracticeCard extends StatelessWidget {
  final AppState state;

  const _QuickPracticeCard({required this.state});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Practice',
          style: GoogleFonts.nunito(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _PracticeButton(
              icon: '🧠',
              label: 'Review',
              color: AppColors.purple,
              bgColor: AppColors.purpleLight,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ReviewScreen()),
              ),
            ),
            const SizedBox(width: 10),
            _PracticeButton(
              icon: '🎯',
              label: 'Quick Quiz',
              color: AppColors.secondary,
              bgColor: AppColors.secondaryLight,
              onTap: () {
                final words = state.allWords;
                if (words.isEmpty) return;
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => QuizScreen(words: words, lessonId: null),
                  ),
                );
              },
            ),
            const SizedBox(width: 10),
            _PracticeButton(
              icon: '📖',
              label: 'Flashcards',
              color: AppColors.yellow,
              bgColor: AppColors.yellowLight,
              onTap: () {
                final words = state.allWords;
                if (words.isEmpty) return;
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => FlashcardScreen(words: words),
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _PracticeButton extends StatelessWidget {
  final String icon, label;
  final Color color, bgColor;
  final VoidCallback onTap;

  const _PracticeButton({
    required this.icon,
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
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(AppDimens.radiusMd),
          ),
          child: Column(
            children: [
              Text(icon, style: const TextStyle(fontSize: 24)),
              const SizedBox(height: 6),
              Text(
                label,
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Lesson Journey ────────────────────────────────────────────────────────────
class _LessonJourney extends StatelessWidget {
  final AppState state;

  const _LessonJourney({required this.state});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Your Journey',
          style: GoogleFonts.nunito(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 16),
        ...state.allLessons.asMap().entries.map((entry) {
          final lesson = entry.value;
          final lp = state.lessonProgress[lesson.id];
          final isUnlocked = lp?.isUnlocked ?? false;
          final isCompleted = lp?.isCompleted ?? false;
          final isLast = entry.key == state.allLessons.length - 1;

          return Column(
            children: [
              _LessonNode(
                lesson: lesson,
                isUnlocked: isUnlocked,
                isCompleted: isCompleted,
                onTap: isUnlocked
                    ? () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                LessonIntroScreen(lesson: lesson),
                          ),
                        )
                    : null,
              ),
              if (!isLast)
                Container(
                  width: 2,
                  height: 28,
                  color: isUnlocked
                      ? AppColors.green.withValues(alpha: 0.3)
                      : AppColors.textHint.withValues(alpha: 0.3),
                ),
            ],
          );
        }),
      ],
    );
  }
}

class _LessonNode extends StatelessWidget {
  final dynamic lesson;
  final bool isUnlocked, isCompleted;
  final VoidCallback? onTap;

  const _LessonNode({
    required this.lesson,
    required this.isUnlocked,
    required this.isCompleted,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isCompleted
        ? AppColors.greenLight
        : isUnlocked
            ? AppColors.primaryLight
            : AppColors.surfaceVariant;

    final textColor = isCompleted
        ? AppColors.green
        : isUnlocked
            ? AppColors.primary
            : AppColors.textHint;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppDimens.radiusMd),
          border: Border.all(
            color: textColor.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Text(
              isCompleted
                  ? '✅'
                  : isUnlocked
                      ? lesson.emoji as String
                      : '🔒',
              style: const TextStyle(fontSize: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Lesson ${lesson.id}',
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                  Text(
                    lesson.title as String,
                    style: GoogleFonts.nunito(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '${lesson.wordCount} words',
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (isUnlocked)
              Icon(
                Icons.chevron_right_rounded,
                color: textColor,
                size: 28,
              )
            else
              const Icon(
                Icons.lock_outline_rounded,
                color: AppColors.textHint,
                size: 24,
              ),
          ],
        ),
      ),
    );
  }
}
