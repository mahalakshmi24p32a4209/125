import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_progress.dart';
import '../models/lesson.dart';

/// All local persistence through SharedPreferences.
/// Clean abstraction — swap storage backend here without touching UI.
class StorageService {
  static const _keyUserProgress = 'user_progress';
  static const _keyWordProgress = 'word_progress';
  static const _keyLessonProgress = 'lesson_progress';
  static const _keyOnboardingDone = 'onboarding_done';
  static const _keySoundEnabled = 'sound_enabled';
  static const _keySpeechRate = 'speech_rate';
  static const _keyAnimationsEnabled = 'animations_enabled';
  static const _keyDarkMode = 'dark_mode';

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  SharedPreferences get prefs {
    if (_prefs == null) throw StateError('StorageService not initialized');
    return _prefs!;
  }

  // ── Onboarding ──────────────────────────────────────────────────────────────

  bool get isOnboardingDone => prefs.getBool(_keyOnboardingDone) ?? false;
  Future<void> setOnboardingDone() => prefs.setBool(_keyOnboardingDone, true);

  // ── User Progress ────────────────────────────────────────────────────────────

  UserProgress loadUserProgress() {
    final raw = prefs.getString(_keyUserProgress);
    if (raw == null) return UserProgress();
    try {
      return UserProgress.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return UserProgress();
    }
  }

  Future<void> saveUserProgress(UserProgress progress) async {
    await prefs.setString(_keyUserProgress, jsonEncode(progress.toJson()));
  }

  // ── Word Progress ────────────────────────────────────────────────────────────

  Map<String, WordProgress> loadWordProgress() {
    final raw = prefs.getString(_keyWordProgress);
    if (raw == null) return {};
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return map.map(
        (k, v) => MapEntry(k, WordProgress.fromJson(v as Map<String, dynamic>)),
      );
    } catch (_) {
      return {};
    }
  }

  Future<void> saveWordProgress(Map<String, WordProgress> progress) async {
    final map = progress.map((k, v) => MapEntry(k, v.toJson()));
    await prefs.setString(_keyWordProgress, jsonEncode(map));
  }

  // ── Lesson Progress ──────────────────────────────────────────────────────────

  Map<int, LessonProgress> loadLessonProgress() {
    final raw = prefs.getString(_keyLessonProgress);
    if (raw == null) return {};
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return map.map(
        (k, v) => MapEntry(
            int.parse(k), LessonProgress.fromJson(v as Map<String, dynamic>)),
      );
    } catch (_) {
      return {};
    }
  }

  Future<void> saveLessonProgress(Map<int, LessonProgress> progress) async {
    final map = progress.map((k, v) => MapEntry(k.toString(), v.toJson()));
    await prefs.setString(_keyLessonProgress, jsonEncode(map));
  }

  // ── Settings ─────────────────────────────────────────────────────────────────

  bool get soundEnabled => prefs.getBool(_keySoundEnabled) ?? true;
  Future<void> setSoundEnabled(bool v) => prefs.setBool(_keySoundEnabled, v);

  double get speechRate => prefs.getDouble(_keySpeechRate) ?? 0.5;
  Future<void> setSpeechRate(double v) => prefs.setDouble(_keySpeechRate, v);

  bool get animationsEnabled =>
      prefs.getBool(_keyAnimationsEnabled) ?? true;
  Future<void> setAnimationsEnabled(bool v) =>
      prefs.setBool(_keyAnimationsEnabled, v);

  bool get darkMode => prefs.getBool(_keyDarkMode) ?? false;
  Future<void> setDarkMode(bool v) => prefs.setBool(_keyDarkMode, v);

  // ── Reset ─────────────────────────────────────────────────────────────────────

  Future<void> resetAllProgress() async {
    await prefs.remove(_keyUserProgress);
    await prefs.remove(_keyWordProgress);
    await prefs.remove(_keyLessonProgress);
    // Keep settings intact
  }
}
