/// Progress tracking for a single vocabulary word using spaced repetition.
/// Status values: 'new', 'learning', 'review', 'mastered'
class WordProgress {
  final String wordId;
  String status; // 'new' | 'learning' | 'review' | 'mastered'
  int repetitions;
  int intervalDays;
  double easeFactor; // SM-2 ease factor, starts at 2.5
  DateTime? nextReview;
  int correctCount;
  int incorrectCount;
  DateTime? lastSeen;

  WordProgress({
    required this.wordId,
    this.status = 'new',
    this.repetitions = 0,
    this.intervalDays = 1,
    this.easeFactor = 2.5,
    this.nextReview,
    this.correctCount = 0,
    this.incorrectCount = 0,
    this.lastSeen,
  });

  /// True when the word should be reviewed today.
  bool get isDueForReview {
    if (nextReview == null) return false;
    final now = DateTime.now();
    return nextReview!.isBefore(now) || nextReview!.isAtSameMomentAs(now);
  }

  int get totalAttempts => correctCount + incorrectCount;

  double get accuracy =>
      totalAttempts == 0 ? 0 : correctCount / totalAttempts;

  Map<String, dynamic> toJson() => {
        'wordId': wordId,
        'status': status,
        'repetitions': repetitions,
        'intervalDays': intervalDays,
        'easeFactor': easeFactor,
        'nextReview': nextReview?.toIso8601String(),
        'correctCount': correctCount,
        'incorrectCount': incorrectCount,
        'lastSeen': lastSeen?.toIso8601String(),
      };

  factory WordProgress.fromJson(Map<String, dynamic> json) => WordProgress(
        wordId: json['wordId'] as String,
        status: json['status'] as String? ?? 'new',
        repetitions: json['repetitions'] as int? ?? 0,
        intervalDays: json['intervalDays'] as int? ?? 1,
        easeFactor: (json['easeFactor'] as num?)?.toDouble() ?? 2.5,
        nextReview: json['nextReview'] != null
            ? DateTime.parse(json['nextReview'] as String)
            : null,
        correctCount: json['correctCount'] as int? ?? 0,
        incorrectCount: json['incorrectCount'] as int? ?? 0,
        lastSeen: json['lastSeen'] != null
            ? DateTime.parse(json['lastSeen'] as String)
            : null,
      );
}

/// Overall user progress and gamification data.
class UserProgress {
  int xp;
  int level;
  int streakDays;
  DateTime? lastStreakDate;
  int dailyGoal; // number of words
  int wordsStudiedToday;
  DateTime? lastStudyDate;
  bool dailyGoalCompletedToday;

  UserProgress({
    this.xp = 0,
    this.level = 1,
    this.streakDays = 0,
    this.lastStreakDate,
    this.dailyGoal = 20,
    this.wordsStudiedToday = 0,
    this.lastStudyDate,
    this.dailyGoalCompletedToday = false,
  });

  Map<String, dynamic> toJson() => {
        'xp': xp,
        'level': level,
        'streakDays': streakDays,
        'lastStreakDate': lastStreakDate?.toIso8601String(),
        'dailyGoal': dailyGoal,
        'wordsStudiedToday': wordsStudiedToday,
        'lastStudyDate': lastStudyDate?.toIso8601String(),
        'dailyGoalCompletedToday': dailyGoalCompletedToday,
      };

  factory UserProgress.fromJson(Map<String, dynamic> json) => UserProgress(
        xp: json['xp'] as int? ?? 0,
        level: json['level'] as int? ?? 1,
        streakDays: json['streakDays'] as int? ?? 0,
        lastStreakDate: json['lastStreakDate'] != null
            ? DateTime.parse(json['lastStreakDate'] as String)
            : null,
        dailyGoal: json['dailyGoal'] as int? ?? 20,
        wordsStudiedToday: json['wordsStudiedToday'] as int? ?? 0,
        lastStudyDate: json['lastStudyDate'] != null
            ? DateTime.parse(json['lastStudyDate'] as String)
            : null,
        dailyGoalCompletedToday:
            json['dailyGoalCompletedToday'] as bool? ?? false,
      );
}
