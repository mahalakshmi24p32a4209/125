import 'package:flutter/material.dart';
import '../models/user_progress.dart';
import '../models/lesson.dart';
import '../models/vocabulary_word.dart';
import '../services/storage_service.dart';
import '../services/spaced_repetition_service.dart';
import '../data/vocabulary_data.dart';
import '../utils/constants.dart';

/// Central state provider for the whole app.
/// Wrap the app in ChangeNotifierProvider<AppState>.
class AppState extends ChangeNotifier {
  final StorageService _storage;
  final SpacedRepetitionService _srs = SpacedRepetitionService();

  AppState(this._storage);

  // ── Core data ────────────────────────────────────────────────────────────────
  late UserProgress _userProgress;
  late Map<String, WordProgress> _wordProgress;
  late Map<int, LessonProgress> _lessonProgress;

  bool _soundEnabled = true;
  double _speechRate = 0.5;
  bool _animationsEnabled = true;
  bool _darkMode = false;
  bool _initialized = false;

  // ── Getters ──────────────────────────────────────────────────────────────────
  UserProgress get userProgress => _userProgress;
  Map<String, WordProgress> get wordProgress => _wordProgress;
  Map<int, LessonProgress> get lessonProgress => _lessonProgress;
  bool get soundEnabled => _soundEnabled;
  double get speechRate => _speechRate;
  bool get animationsEnabled => _animationsEnabled;
  bool get darkMode => _darkMode;
  bool get initialized => _initialized;

  List<VocabularyWord> get allWords => kVocabularyWords;
  List<Lesson> get allLessons => kLessons;

  // ── Init ─────────────────────────────────────────────────────────────────────
  Future<void> initialize() async {
    _userProgress = _storage.loadUserProgress();
    _wordProgress = _storage.loadWordProgress();
    _lessonProgress = _storage.loadLessonProgress();
    _soundEnabled = _storage.soundEnabled;
    _speechRate = _storage.speechRate;
    _animationsEnabled = _storage.animationsEnabled;
    _darkMode = _storage.darkMode;

    // Unlock ALL lessons so users can freely access any lesson
    for (final lesson in kLessons) {
      _lessonProgress.putIfAbsent(
        lesson.id,
        () => LessonProgress(lessonId: lesson.id, isUnlocked: true),
      );
      // Also ensure any existing lesson progress is unlocked
      _lessonProgress[lesson.id]?.isUnlocked = true;
    }

    // Initialize missing word progress
    for (final word in kVocabularyWords) {
      _wordProgress.putIfAbsent(word.id, () => WordProgress(wordId: word.id));
    }

    _checkDailyReset();
    _initialized = true;
    notifyListeners();
  }

  // ── Daily reset check ────────────────────────────────────────────────────────
  void _checkDailyReset() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (_userProgress.lastStudyDate != null) {
      final lastDate = DateTime(
        _userProgress.lastStudyDate!.year,
        _userProgress.lastStudyDate!.month,
        _userProgress.lastStudyDate!.day,
      );

      // If last study was yesterday or earlier, check streak
      if (today.difference(lastDate).inDays >= 1) {
        _userProgress.wordsStudiedToday = 0;
        _userProgress.dailyGoalCompletedToday = false;

        // Break streak if more than 1 day has passed
        if (today.difference(lastDate).inDays > 1) {
          _userProgress.streakDays = 0;
        }
      }
    }
  }

  // ── XP & Level ───────────────────────────────────────────────────────────────
  Future<void> addXp(int amount) async {
    _userProgress.xp += amount;
    final level = AppConstants.levelForXp(_userProgress.xp);
    _userProgress.level = level.number;
    await _save();
    notifyListeners();
  }

  // ── Streak ───────────────────────────────────────────────────────────────────
  Future<void> _checkAndUpdateStreak() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (_userProgress.lastStreakDate == null) {
      _userProgress.streakDays = 1;
      _userProgress.lastStreakDate = today;
    } else {
      final lastStreak = DateTime(
        _userProgress.lastStreakDate!.year,
        _userProgress.lastStreakDate!.month,
        _userProgress.lastStreakDate!.day,
      );

      if (today.difference(lastStreak).inDays == 1) {
        // Consecutive day
        _userProgress.streakDays++;
        _userProgress.lastStreakDate = today;
      } else if (today.isAtSameMomentAs(lastStreak)) {
        // Same day, no change
      } else {
        // Gap — reset
        _userProgress.streakDays = 1;
        _userProgress.lastStreakDate = today;
      }
    }
  }

  // ── Word progress ─────────────────────────────────────────────────────────────
  Future<bool> recordWordAnswer(
      String wordId, SRQuality quality) async {
    final progress = _wordProgress[wordId] ??
        WordProgress(wordId: wordId);
    _wordProgress[wordId] = _srs.processAnswer(progress, quality);

    // Update study count
    final now = DateTime.now();
    _userProgress.lastStudyDate = now;
    _userProgress.wordsStudiedToday++;

    bool goalJustCompleted = false;

    // Check daily goal completion
    if (!_userProgress.dailyGoalCompletedToday &&
        _userProgress.wordsStudiedToday >= _userProgress.dailyGoal) {
      _userProgress.dailyGoalCompletedToday = true;
      await _checkAndUpdateStreak();
      await addXp(AppConstants.xpDailyGoal);
      goalJustCompleted = true;
    }

    await addXp(quality != SRQuality.forgot ? AppConstants.xpCorrectAnswer : 0);
    await _save();
    notifyListeners();
    return goalJustCompleted;
  }

  // ── Lesson ───────────────────────────────────────────────────────────────────
  Future<void> completeLessonWord(int lessonId, String wordId) async {
    final lp = _lessonProgress[lessonId]!;
    if (!lp.isUnlocked) return;

    final lesson = kLessons.firstWhere((l) => l.id == lessonId);
    final wordIdx = lesson.wordIds.indexOf(wordId);
    if (wordIdx + 1 > lp.wordsCompleted) {
      lp.wordsCompleted = wordIdx + 1;
    }
    await _storage.saveLessonProgress(_lessonProgress);
    notifyListeners();
  }

  Future<void> completeLesson(int lessonId, int accuracyPct) async {
    final lp = _lessonProgress[lessonId]!;
    final lesson = kLessons.firstWhere((l) => l.id == lessonId);
    lp.isCompleted = true;
    lp.wordsCompleted = lesson.wordIds.length;
    lp.timesCompleted++;
    if (accuracyPct > lp.highScore) lp.highScore = accuracyPct;

    // Unlock next lesson
    final lessonIdx = kLessons.indexWhere((l) => l.id == lessonId);
    if (lessonIdx < kLessons.length - 1) {
      final nextId = kLessons[lessonIdx + 1].id;
      _lessonProgress[nextId]?.isUnlocked = true;
    }

    await addXp(AppConstants.xpLessonComplete);
    await _storage.saveLessonProgress(_lessonProgress);
    notifyListeners();
  }

  Future<void> recordQuizScore(int? lessonId, int scorePct) async {
    if (lessonId != null && _lessonProgress.containsKey(lessonId)) {
      final lp = _lessonProgress[lessonId]!;
      if (scorePct > lp.highScore) {
        lp.highScore = scorePct;
      }
      await _storage.saveLessonProgress(_lessonProgress);
    }
    await addXp((scorePct * 0.5).round());
    notifyListeners();
  }

  // ── Review queue ──────────────────────────────────────────────────────────────
  List<WordProgress> getDueReviews() {
    return _srs.getDueWords(_wordProgress.values.toList());
  }

  List<WordProgress> getDifficultWords() {
    return _wordProgress.values
        .where((p) => p.incorrectCount > 0)
        .toList()
      ..sort((a, b) => b.incorrectCount.compareTo(a.incorrectCount));
  }

  // ── Stats ─────────────────────────────────────────────────────────────────────
  int get masteredCount =>
      _wordProgress.values.where((p) => p.status == 'mastered').length;

  int get learnedCount =>
      _wordProgress.values.where((p) => p.status != 'new').length;

  double get overallAccuracy {
    int correct = 0, total = 0;
    for (final p in _wordProgress.values) {
      correct += p.correctCount;
      total += p.totalAttempts;
    }
    return total == 0 ? 0 : correct / total;
  }

  // ── Settings ──────────────────────────────────────────────────────────────────
  Future<void> setSoundEnabled(bool v) async {
    _soundEnabled = v;
    await _storage.setSoundEnabled(v);
    notifyListeners();
  }

  Future<void> setSpeechRate(double v) async {
    _speechRate = v;
    await _storage.setSpeechRate(v);
    notifyListeners();
  }

  Future<void> setAnimationsEnabled(bool v) async {
    _animationsEnabled = v;
    await _storage.setAnimationsEnabled(v);
    notifyListeners();
  }

  Future<void> setDarkMode(bool v) async {
    _darkMode = v;
    await _storage.setDarkMode(v);
    notifyListeners();
  }

  Future<void> setDailyGoal(int goal) async {
    _userProgress.dailyGoal = goal;
    await _save();
    notifyListeners();
  }

  // ── Reset ─────────────────────────────────────────────────────────────────────
  Future<void> resetAllProgress() async {
    await _storage.resetAllProgress();
    _userProgress = UserProgress();
    _wordProgress = {};
    _lessonProgress = {};
    await initialize();
  }

  // ── Persistence ───────────────────────────────────────────────────────────────
  Future<void> _save() async {
    await _storage.saveUserProgress(_userProgress);
    await _storage.saveWordProgress(_wordProgress);
    await _storage.saveLessonProgress(_lessonProgress);
  }
}
