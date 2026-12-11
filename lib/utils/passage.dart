import '../data/bible_books.dart';
import '../data/models/bible_model.dart';
import 'verse_aliases.dart';

const Map<String, String> _bookAliases = {
  'psalm': 'Psalms',
  'song of songs': 'Song of Solomon',
  'revelations': 'Revelation',
};

/// Resolves [raw] to its canonical English book name in [kBibleBookNames],
/// accepting common singular or alternate forms (e.g. "Psalm", "Song of Songs").
String? canonicalBookName(String raw) {
  final wanted = raw.trim().toLowerCase();
  if (wanted.isEmpty) return null;
  final mapped = _bookAliases[wanted];
  if (mapped != null) return mapped;
  for (final name in kBibleBookNames) {
    if (name.toLowerCase() == wanted) return name;
  }
  return null;
}

/// A parsed scripture reference: "Book C", "Book C:V", "Book C:V-V",
/// "Book C:V-C:V", or a comma list of verses ("Book C:V, V").
class PassageRef {
  final String bookName;
  final int chapter;
  final int startVerse;
  final int? endVerse;

  /// Last chapter for cross-chapter ranges (Genesis 1:1-3:24).
  final int? endChapter;

  /// Whole-chapter reference ("Genesis 1"): every verse.
  final bool wholeChapter;

  /// Further verses named after a comma ("Joh 1:3, 10").
  final List<int> moreVerses;

  const PassageRef({
    required this.bookName,
    required this.chapter,
    required this.startVerse,
    this.endVerse,
    this.endChapter,
    this.wholeChapter = false,
    this.moreVerses = const [],
  });

  static final RegExp _exp =
      RegExp(r'(.+?)\s+(\d+)(?::(\d+)(?:-(\d+)(?::(\d+))?)?)?$');

  /// Parses [reference]; null when it is not a recognizable reference.
  static PassageRef? parse(String reference) {
    // Comma lists carry the book/chapter on the first item only.
    final items = reference.split(',');
    final match = _exp.firstMatch(items.first.trim());
    if (match == null) return null;
    final startVerseStr = match.group(3);
    final midChapterStr = match.group(4);
    final endVerseStr = match.group(5);
    final endChapter = midChapterStr != null && endVerseStr != null
        ? int.parse(midChapterStr)
        : null;
    final book = match.group(1)!.trim();
    return PassageRef(
      bookName: VerseBookAliases.canonical(book) ?? book,
      chapter: int.parse(match.group(2)!),
      startVerse: startVerseStr == null ? 1 : int.parse(startVerseStr),
      endChapter: endChapter,
      endVerse: endChapter != null
          ? int.parse(endVerseStr!)
          : (midChapterStr != null ? int.parse(midChapterStr) : null),
      wholeChapter: startVerseStr == null,
      moreVerses: [
        for (final item in items.skip(1))
          if (int.tryParse(item.trim()) case final verse?) verse,
      ],
    );
  }
}

/// One verse of a resolved passage. [label] is the verse number, or
/// "chapter:verse" when the passage spans chapters.
typedef PassageVerse = ({String label, String text});

/// Resolves [passage] against loaded [books]. Returns null when the book or
/// chapter is missing, and an empty list when no verse in range exists.
List<PassageVerse>? resolvePassage(List<BibleBook> books, PassageRef passage) {
  final targetName = canonicalBookName(passage.bookName) ?? passage.bookName;
  BibleBook? book;
  for (final b in books) {
    if (b.name == targetName) {
      book = b;
      break;
    }
  }
  final chapter = passage.chapter;
  if (book == null || chapter <= 0 || chapter > book.chapters.length) {
    return null;
  }
  final lastChapter =
      (passage.endChapter ?? chapter).clamp(chapter, book.chapters.length);
  final out = <PassageVerse>[];
  final seen = <int>{};
  for (var ch = chapter; ch <= lastChapter; ch++) {
    final chapterData = book.chapters[ch - 1];
    final firstV = ch == chapter ? passage.startVerse : 1;
    final lastV = ch == lastChapter
        ? (passage.wholeChapter
            ? chapterData.verses.length
            : (passage.endVerse ?? passage.startVerse))
        : chapterData.verses.length;
    for (final verse in chapterData.verses) {
      if (verse.number < firstV || verse.number > lastV) continue;
      if (!seen.add(ch * 1000 + verse.number)) continue;
      out.add((
        label:
            lastChapter == chapter ? '${verse.number}' : '$ch:${verse.number}',
        text: verse.text,
      ));
    }
  }

  // "Joh 1:3, 10" names verses outside the range; append them in order. Look
  // the verse up by its number, never by list index: a pack may hold only the
  // verses it has text for.
  if (!passage.wholeChapter && lastChapter == chapter) {
    final chapterData = book.chapters[chapter - 1];
    for (final number in passage.moreVerses) {
      if (!seen.add(chapter * 1000 + number)) continue;
      for (final verse in chapterData.verses) {
        if (verse.number != number) continue;
        out.add((label: '$number', text: verse.text));
        break;
      }
    }
  }
  return out;
}
