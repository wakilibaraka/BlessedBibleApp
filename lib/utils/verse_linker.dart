import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'verse_aliases.dart';

/// Finds scripture references in commentary prose and makes them tappable.
///
/// Recognises the canonical book names and the packs' abbreviations
/// ("Heb 7:1", "2Ti 3:5", "Ps 119:105"), including comma verse lists and
/// ranges. A reference is passed on in canonical form so [PassageRef] can
/// resolve it.
///
/// Print-era commentary often drops the book and cites only "chapter 7" or
/// "verse 44", which refer to the book (and chapter) the entry is discussing.
/// Callers that know that scope pass it as [parse]'s `scopeBook` and
/// `scopeChapter`; a bare verse also resolves against the nearest earlier
/// reference to the same book in the text, which is the chapter the entry
/// itself states. Without any of that those citations stay plain text.
class VerseLinker {
  static final RegExp _regex = () {
    final aliases = VerseBookAliases.aliases
        .map((alias) => alias.replaceAll(' ', r'\s+').replaceAll('.', r'\.'))
        .join('|');
    // Group 1: book spelling. Group 2: chapter, verse(s) and ranges.
    return RegExp(
      '(?<![A-Za-z0-9])($aliases)\\.?\\s+(${VerseBookAliases.numbersPattern})(?!\\d)',
    );
  }();

  /// A book spelling the OCR pass damaged, e.g. "1Matt. 26:48", "JLuke 23:34",
  /// "Rorn. 5:1". Group 1 is the fused token, group 2 the numbers. The token
  /// shape is deliberately loose; [VerseBookAliases.resolveDamaged] decides
  /// which spellings are provably a book, so ordinary prose stays plain.
  static final RegExp _damageRegex = RegExp(
    r'(?<![A-Za-z0-9])((?:[1-3]\s?|[JTI])?[A-Z][A-Za-z]{1,9})\.?\s+'
    r'(\d+:\d+(?:[-\u2013]\d+)?)'
    r'(?![A-Za-z0-9])',
  );

  /// A citation that names no book: "chapter 7", "chap. 7:24", "verses 41-43",
  /// "ver. 3", "v. 3". Group 1 is the chapter keyword, 2 its number and 3 an
  /// optional verse; group 4 is the verse keyword, 5 its verse(s).
  static final RegExp _contextRegex = RegExp(
    r'(?<![A-Za-z0-9])'
    r'(?:(chapter|chap\.|ch\.)\s*(\d+)(?::\s*(\d+(?:[-\u2013]\d+)?))?'
    r'|(verses|verse|ver\.|vs\.|v\.)\s*(\d+(?:[-\u2013]\d+)?))'
    // A colon and number after a verse ("Verses 12:19") is a chapter:verse,
    // not a verse of the current chapter; linking half of it would open the
    // wrong passage, so leave those alone. A colon before quoted speech
    // ("verse 47: \"The king answered\"") is fine.
    r'(?![A-Za-z0-9])(?!:\s*\d)',
    caseSensitive: false,
  );

  /// Parses a string and returns a list of TextSpans, separating normal text from Bible references.
  ///
  /// [scopeBook] and [scopeChapter] are the passage the surrounding entry
  /// discusses; they resolve book-less citations. [scopeChapter] is required
  /// for a "verse N" citation to be linked, unless the text itself named that
  /// book and chapter earlier.
  static List<InlineSpan> parse(
    String text, {
    TextStyle? defaultStyle,
    TextStyle? referenceStyle,
    TextStyle? numberStyle,
    GestureRecognizer Function(String reference)? recognizerBuilder,
    String Function(String reference)? semanticLabel,
    String? scopeBook,
    int? scopeChapter,
  }) {
    final references = <_Reference>[
      for (final match in _regex.allMatches(text))
        _bookReference(match, scopeBook),
    ];
    for (final match in _damageRegex.allMatches(text)) {
      if (_overlaps(references, match.start, match.end)) continue;
      final reference = _damagedReference(match);
      if (reference != null) references.add(reference);
    }
    for (final match in _contextRegex.allMatches(text)) {
      if (_overlaps(references, match.start, match.end)) continue;
      // "Rev. Ver. 1" / "Rev. [Ver. 1]" is a margin note for the Revised
      // Version, not a verse.
      final lead =
          text.substring((match.start - 9).clamp(0, text.length), match.start);
      if (RegExp(r'(?:^|[^A-Za-z])(?:Rev|R)\.\s*\[?\s*$').hasMatch(lead)) {
        continue;
      }
      // "chap. 4" on its own is as often a book part as a chapter of
      // scripture ("Mosheim, cent. 4, part 2, chap. 4"); only the spelled-out
      // word or a chapter:verse is taken as scripture.
      final chapterKeyword = match.group(1)?.toLowerCase();
      if ((chapterKeyword == 'chap.' || chapterKeyword == 'ch.') &&
          match.group(3) == null) {
        continue;
      }
      final context =
          _contextFor(references, match.start, scopeBook, scopeChapter);
      if (context.book == null) continue;
      final reference =
          _contextReference(match, context.book!, context.chapter);
      if (reference != null) references.add(reference);
    }
    references.sort((a, b) => a.start.compareTo(b.start));

    final List<InlineSpan> spans = [];
    int lastMatchEnd = 0;

    for (final reference in references) {
      if (reference.start > lastMatchEnd) {
        spans.add(TextSpan(
          text: text.substring(lastMatchEnd, reference.start),
          style: defaultStyle,
        ));
      }

      // NOTE: the recognizer must live on the leaf spans, not the parent:
      // Flutter's hit test only consults the deepest span under the
      // pointer, so a parent-only recognizer never fires.
      final recognizer = recognizerBuilder?.call(reference.canonical);
      // One recognized leaf per reference: Flutter gives every recognized
      // span its own semantics node, so split leaves would be read as
      // several links ("Heb", " ", "7:1") instead of "Hebrews 7, Verse 1".
      if (semanticLabel != null) {
        spans.add(TextSpan(
          text: reference.printed,
          style: numberStyle ?? referenceStyle ?? defaultStyle,
          recognizer: recognizer,
          semanticsLabel: semanticLabel(reference.canonical),
        ));
        lastMatchEnd = reference.end;
        continue;
      }
      final prefix = reference.printed.substring(0, reference.numbersAt);
      final gap = prefix.endsWith(' ');
      spans.add(TextSpan(
        style: referenceStyle ?? defaultStyle,
        children: [
          if (prefix.isNotEmpty)
            TextSpan(
              text: gap ? prefix.substring(0, prefix.length - 1) : prefix,
              recognizer: recognizer,
            ),
          if (gap) TextSpan(text: ' ', recognizer: recognizer),
          TextSpan(
            text: reference.printed.substring(reference.numbersAt),
            style: numberStyle,
            recognizer: recognizer,
          ),
        ],
      ));

      lastMatchEnd = reference.end;
    }

    if (lastMatchEnd < text.length) {
      spans.add(TextSpan(
        text: text.substring(lastMatchEnd),
        style: defaultStyle,
      ));
    }

    return spans;
  }

  static bool _overlaps(List<_Reference> hits, int start, int end) =>
      hits.any((hit) => start < hit.end && hit.start < end);

  /// The book and chapter a book-less citation at [position] belongs to: the
  /// entry's own scope, or else the nearest earlier reference the text itself
  /// printed ("[Verse 26]" after "Hebrews 9:24"). Null chapter when the text
  /// never names one, so the citation is left alone rather than guessed.
  static ({String? book, int? chapter}) _contextFor(
    List<_Reference> references,
    int position,
    String? scopeBook,
    int? scopeChapter,
  ) {
    if (scopeChapter != null) return (book: scopeBook, chapter: scopeChapter);
    _Reference? nearest;
    for (final reference in references) {
      if (reference.end > position || reference.chapter == null) continue;
      if (nearest == null || reference.end > nearest.end) nearest = reference;
    }
    if (nearest != null) return (book: nearest.book, chapter: nearest.chapter);
    return (book: scopeBook, chapter: null);
  }

  /// A book-prefixed citation, displayed exactly as printed ("ch. 7 v. 3"
  /// stays on the page) while the recognizer receives the canonical "7:3" it
  /// can resolve.
  static _Reference _bookReference(RegExpMatch match, String? scopeBook) {
    final book = match.group(1)!;
    final printedNumbers = match.group(2)!;
    final numbers = VerseBookAliases.normalizeNumbers(printedNumbers);
    // The sheet, deep link and preview all resolve canonical names, so an
    // abbreviation is linked as the book it stands for ("Heb 7:1" opens
    // Hebrews 7:1) while the page keeps the printer's spelling.
    final canonical = _canonicalBook(book, scopeBook);
    final printed = match.group(0)!;
    return _Reference(
      start: match.start,
      end: match.end,
      printed: printed,
      // The numbers end the match, and a numbered book ("1 Sam") puts a digit
      // in its own name, so split from the end rather than at the first digit.
      numbersAt: printed.length - printedNumbers.length,
      canonical: '$canonical $numbers',
      book: canonical,
      chapter: _leadingNumber(numbers),
    );
  }

  /// A citation whose book spelling had a footnote digit or stray glyph fused
  /// to it. Only repaired spellings that resolve without guessing are linked.
  static _Reference? _damagedReference(RegExpMatch match) {
    final token = match.group(1)!.trim();
    // A known spelling is the main pass's job; this one is only for damage.
    if (VerseBookAliases.canonical(token) != null) return null;
    final numbers = match.group(2)!;
    final chapter = _leadingNumber(numbers);
    if (chapter == null) return null;
    final canonical = VerseBookAliases.resolveDamaged(token, chapter);
    if (canonical == null) return null;

    final printed = match.group(0)!;
    return _Reference(
      start: match.start,
      end: match.end,
      printed: printed,
      numbersAt: printed.length - numbers.length,
      canonical: '$canonical ${numbers.replaceAll('\u2013', '-')}',
      book: canonical,
      chapter: chapter,
    );
  }

  /// A citation that relies on the entry's scope: "chapter 7" under Daniel is
  /// Daniel 7, "verse 44" under Daniel 7 is Daniel 7:44.
  static _Reference? _contextReference(
    RegExpMatch match,
    String scopeBook,
    int? chapter,
  ) {
    final String numbers;
    if (match.group(1) != null) {
      final printedChapter = match.group(2)!;
      final verse = match.group(3);
      numbers = verse == null ? printedChapter : '$printedChapter:$verse';
      chapter = int.tryParse(printedChapter);
    } else {
      // A verse without a chapter has nothing to resolve against.
      if (chapter == null) return null;
      numbers = '$chapter:${match.group(5)!}';
    }
    final printed = match.group(0)!;
    return _Reference(
      start: match.start,
      end: match.end,
      printed: printed,
      numbersAt: printed.indexOf(RegExp(r'\d')),
      canonical: '$scopeBook ${numbers.replaceAll('\u2013', '-')}',
      book: scopeBook,
      chapter: chapter,
    );
  }

  /// The book an abbreviation stands for: the scope settles an ambiguous print
  /// form, otherwise its conventional meaning is used.
  static String _canonicalBook(String book, String? scopeBook) {
    final candidates = VerseBookAliases.candidates(book);
    if (candidates.isEmpty) return book;
    if (scopeBook != null && candidates.contains(scopeBook)) return scopeBook;
    return candidates.first;
  }

  static int? _leadingNumber(String numbers) {
    final match = RegExp(r'\d+').firstMatch(numbers);
    return match == null ? null : int.tryParse(match.group(0)!);
  }
}

/// One citation found in the text: its span in the string, the text as printed
/// (split at [numbersAt] so the verse numbers keep their own style) and the
/// canonical reference the tap resolves.
class _Reference {
  final int start;
  final int end;
  final String printed;
  final int numbersAt;
  final String canonical;

  /// The book and chapter this reference names, used to resolve later
  /// book-less citations in the same text.
  final String book;
  final int? chapter;

  const _Reference({
    required this.start,
    required this.end,
    required this.printed,
    required this.numbersAt,
    required this.canonical,
    required this.book,
    required this.chapter,
  });
}
