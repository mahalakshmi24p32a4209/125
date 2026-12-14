/// A card in the spaced repetition review queue.
/// Wraps a word ID and its next review metadata for display.
class ReviewCard {
  final String wordId;
  final DateTime? nextReview;
  final int priority; // higher = more urgent

  const ReviewCard({
    required this.wordId,
    this.nextReview,
    this.priority = 0,
  });
}
