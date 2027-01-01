import '../models/commentary_entry.dart';
import 'commentary_blocks.dart';

/// One word-study term taken from a commentary entry.
class WordStudyTerm {
  final String term;
  final String gloss;
  final String? language;
  final String source;

  const WordStudyTerm({
    required this.term,
    required this.gloss,
    this.language,
    required this.source,
  });
}

/// Extracts the `term--gloss` blocks from [entries], keeping the first gloss
/// for each term name (case-insensitive).
List<WordStudyTerm> wordStudyTermsFor(Iterable<CommentaryEntry> entries) {
  final seen = <String>{};
  final terms = <WordStudyTerm>[];
  for (final entry in entries) {
    final source = entry.source.isNotEmpty ? entry.source : entry.author;
    for (final block in parseCommentaryBlocks(entry.text)) {
      if (block.kind != CommentaryBlockKind.definition) continue;
      final term = (block.term ?? '').trim();
      if (term.isEmpty) continue;
      if (!seen.add(term.toLowerCase())) continue;
      terms.add(WordStudyTerm(
        term: term,
        gloss: block.text,
        language: block.language,
        source: source,
      ));
    }
  }
  return terms;
}

/// True when the entry still has prose or a heading after word-study blocks
/// are moved to the Word Study tab.
bool hasCommentaryProse(String text) => parseCommentaryBlocks(text)
    .any((block) => block.kind != CommentaryBlockKind.definition);

/// Maps each English word in a KJV-with-Strong's verse to its Strong's ids.
///
/// The pack writes tags after the word: `beginning[H7225]`, and a word can
/// carry more than one tag: `created[H1254][H853]`.
Map<String, List<String>> strongsWordsInVerse(String taggedText) {
  final map = <String, List<String>>{};
  final tagged = RegExp(r'([A-Za-z]+)((?:\[\s*[HG]\d+\s*\])+)');
  final id = RegExp(r'\[\s*([HG]\d+)\s*\]');
  for (final match in tagged.allMatches(taggedText)) {
    final word = match.group(1)!.toLowerCase();
    final ids = map.putIfAbsent(word, () => []);
    for (final m in id.allMatches(match.group(2)!)) {
      final value = m.group(1)!;
      if (!ids.contains(value)) ids.add(value);
    }
  }
  return map;
}

/// The Strong's ids for every English word of [term] that appears in
/// [verseWords], in term order and without duplicates.
List<String> strongsIdsForTerm(
  String term,
  Map<String, List<String>> verseWords,
) {
  final ids = <String>[];
  for (final match in RegExp(r'[A-Za-z]+').allMatches(term)) {
    final word = match.group(0)!.toLowerCase();
    if (word.length < 2) continue;
    for (final id in verseWords[word] ?? const <String>[]) {
      if (!ids.contains(id)) ids.add(id);
    }
  }
  return ids;
}
