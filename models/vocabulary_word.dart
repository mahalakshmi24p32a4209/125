/// Represents a single Japanese vocabulary word.
/// Keep vocabulary data separate from user progress.
/// To upgrade from 20 to 500 words, only change vocabulary_data.dart.
class VocabularyWord {
  final String id;
  final int lesson;
  final String japanese; // hiragana/katakana reading
  final String? kanji;   // kanji representation (nullable)
  final String english;  // English meaning(s)
  final String? romaji;  // optional romaji for display

  const VocabularyWord({
    required this.id,
    required this.lesson,
    required this.japanese,
    this.kanji,
    required this.english,
    this.romaji,
  });

  @override
  String toString() => 'VocabularyWord($id: $japanese → $english)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is VocabularyWord && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
