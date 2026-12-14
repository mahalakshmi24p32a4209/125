import '../models/user_progress.dart';

/// Spaced repetition quality grades (maps to flashcard buttons).
enum SRQuality {
  forgot, // quality 0 — review in 10 min
  hard,   // quality 3 — review tomorrow
  easy,   // quality 5 — review in 3+ days
}

/// Service implementing a simple SM-2-inspired spaced repetition algorithm.
/// Completely isolated — easy to swap for a different algorithm later.
class SpacedRepetitionService {
  /// Update a [WordProgress] record based on the user's answer quality.
  /// Returns a mutated copy.
  WordProgress processAnswer(WordProgress progress, SRQuality quality) {
    final now = DateTime.now();
    progress.lastSeen = now;

    switch (quality) {
      case SRQuality.forgot:
        // Reset — review in 10 minutes
        progress.status = 'learning';
        progress.repetitions = 0;
        progress.intervalDays = 0; // sub-day
        progress.nextReview = now.add(const Duration(minutes: 10));
        progress.incorrectCount++;
        // Lower ease factor slightly
        progress.easeFactor =
            (progress.easeFactor - 0.2).clamp(1.3, 2.5);
        break;

      case SRQuality.hard:
        // Review tomorrow
        progress.status = 'learning';
        progress.repetitions = (progress.repetitions + 1).clamp(0, 99);
        progress.intervalDays = 1;
        progress.nextReview = _dateOnly(now.add(const Duration(days: 1)));
        progress.correctCount++;
        progress.easeFactor =
            (progress.easeFactor - 0.15).clamp(1.3, 2.5);
        break;

      case SRQuality.easy:
        progress.correctCount++;
        progress.repetitions++;

        int newInterval;
        if (progress.repetitions == 1) {
          newInterval = 3;
        } else if (progress.repetitions == 2) {
          newInterval = 7;
        } else {
          newInterval =
              (progress.intervalDays * progress.easeFactor).round();
          if (newInterval < 14) newInterval = 14;
          if (newInterval > 30) newInterval = 30;
        }

        progress.intervalDays = newInterval;
        progress.nextReview =
            _dateOnly(now.add(Duration(days: newInterval)));

        // Update ease factor (SM-2 style)
        progress.easeFactor =
            (progress.easeFactor + 0.1).clamp(1.3, 2.5);

        // Promote to review / mastered
        if (progress.repetitions >= 5) {
          progress.status = 'mastered';
        } else if (progress.repetitions >= 2) {
          progress.status = 'review';
        } else {
          progress.status = 'learning';
        }
        break;
    }

    return progress;
  }

  /// Words due today, sorted by priority.
  /// Priority: forgot > hard > due > new
  List<WordProgress> getDueWords(List<WordProgress> allProgress) {
    final now = DateTime.now();
    final due = allProgress.where((p) {
      if (p.status == 'new') return false;
      if (p.status == 'mastered' && !p.isDueForReview) return false;
      return p.isDueForReview;
    }).toList();

    due.sort((a, b) {
      // Forgotten first
      final aScore = _priorityScore(a, now);
      final bScore = _priorityScore(b, now);
      return bScore.compareTo(aScore);
    });

    return due;
  }

  int _priorityScore(WordProgress p, DateTime now) {
    int score = 0;
    // Higher incorrect count = higher priority
    score += p.incorrectCount * 10;
    // More overdue = higher priority
    if (p.nextReview != null) {
      final overdueDays = now.difference(p.nextReview!).inHours;
      if (overdueDays > 0) score += overdueDays;
    }
    return score;
  }

  /// Strip time component for clean date comparison.
  DateTime _dateOnly(DateTime dt) =>
      DateTime(dt.year, dt.month, dt.day);

  /// Quick progress string for display.
  String statusLabel(WordProgress p) {
    switch (p.status) {
      case 'new':
        return 'New';
      case 'learning':
        return 'Learning';
      case 'review':
        return 'Review';
      case 'mastered':
        return 'Mastered';
      default:
        return 'Unknown';
    }
  }
}
