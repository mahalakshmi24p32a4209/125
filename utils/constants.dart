/// XP thresholds and level names.
abstract class AppConstants {
  static const List<LevelDef> levels = [
    LevelDef(1, 'Beginner', 0, 499),
    LevelDef(2, 'Explorer', 500, 999),
    LevelDef(3, 'Student', 1000, 1999),
    LevelDef(4, 'Learner', 2000, 3499),
    LevelDef(5, 'Scholar', 3500, 5999),
    LevelDef(6, 'Adept', 6000, 9999),
    LevelDef(7, 'Expert', 10000, 14999),
    LevelDef(8, 'Master', 15000, 99999),
  ];

  // XP rewards
  static const xpCorrectAnswer = 10;
  static const xpLessonComplete = 50;
  static const xpDailyGoal = 100;
  static const xpReviewSession = 25;
  static const xpPerfectQuiz = 50;
  static const xpPerfectLesson = 50;

  // Daily goal options
  static const List<int> dailyGoalOptions = [10, 20, 30, 50];
  static const defaultDailyGoal = 20;

  // Quiz settings
  static const quizChoicesCount = 4;

  static LevelDef levelForXp(int xp) {
    for (int i = levels.length - 1; i >= 0; i--) {
      if (xp >= levels[i].minXp) return levels[i];
    }
    return levels[0];
  }

  static LevelDef? nextLevel(int currentLevel) {
    final idx = levels.indexWhere((l) => l.number == currentLevel);
    if (idx < 0 || idx >= levels.length - 1) return null;
    return levels[idx + 1];
  }
}

/// Level definition — made public to avoid library_private_types_in_public_api.
class LevelDef {
  final int number;
  final String name;
  final int minXp;
  final int maxXp;

  const LevelDef(this.number, this.name, this.minXp, this.maxXp);

  int get xpRange => maxXp - minXp + 1;

  double progressFraction(int xp) {
    final progress = (xp - minXp).clamp(0, xpRange);
    return progress / xpRange;
  }
}
