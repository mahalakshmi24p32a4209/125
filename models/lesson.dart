/// A lesson grouping words together.
class Lesson {
  final int id;
  final String title;
  final String subtitle;
  final String emoji;
  final List<String> wordIds; // references to VocabularyWord.id

  const Lesson({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.emoji,
    required this.wordIds,
  });

  int get wordCount => wordIds.length;
}

/// Progress state for a single lesson.
class LessonProgress {
  final int lessonId;
  bool isUnlocked;
  bool isCompleted;
  int wordsCompleted;
  int highScore; // percentage 0-100
  int timesCompleted;

  LessonProgress({
    required this.lessonId,
    this.isUnlocked = false,
    this.isCompleted = false,
    this.wordsCompleted = 0,
    this.highScore = 0,
    this.timesCompleted = 0,
  });

  double get progressFraction => wordsCompleted == 0
      ? 0
      : wordsCompleted / 10; // will be overridden by actual word count

  Map<String, dynamic> toJson() => {
        'lessonId': lessonId,
        'isUnlocked': isUnlocked,
        'isCompleted': isCompleted,
        'wordsCompleted': wordsCompleted,
        'highScore': highScore,
        'timesCompleted': timesCompleted,
      };

  factory LessonProgress.fromJson(Map<String, dynamic> json) => LessonProgress(
        lessonId: json['lessonId'] as int,
        isUnlocked: json['isUnlocked'] as bool? ?? false,
        isCompleted: json['isCompleted'] as bool? ?? false,
        wordsCompleted: json['wordsCompleted'] as int? ?? 0,
        highScore: json['highScore'] as int? ?? 0,
        timesCompleted: json['timesCompleted'] as int? ?? 0,
      );
}
