import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'verse_aliases.dart';

/// Finds scripture references in commentary prose and makes them tappable.
///
/// Recognises the canonical book names and the packs' abbreviations
/// ("Heb 7:1", "2Ti 3:5", "Ps 119:105"), including comma verse lists and
/// ranges. A reference is passed on in canonical form so [PassageRef] can
/// resolve it.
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

  /// Parses a string and returns a list of TextSpans, separating normal text from Bible references.
  static List<InlineSpan> parse(
    String text, {
    TextStyle? defaultStyle,
    TextStyle? referenceStyle,
    TextStyle? numberStyle,
    GestureRecognizer Function(String reference)? recognizerBuilder,
  }) {
    final List<InlineSpan> spans = [];
    int lastMatchEnd = 0;

    for (final match in _regex.allMatches(text)) {
      if (match.start > lastMatchEnd) {
        spans.add(TextSpan(
          text: text.substring(lastMatchEnd, match.start),
          style: defaultStyle,
        ));
      }

      final book = match.group(1)!;
      // Displayed exactly as printed ("ch. 7 v. 3" stays on the page) while
      // the recognizer receives the canonical "7:3" it can resolve.
      final printedNumbers = match.group(2)!;
      final numbers = VerseBookAliases.normalizeNumbers(printedNumbers);
      // The sheet, deep link and preview all resolve canonical names, so an
      // abbreviation is linked as the book it stands for ("Heb 7:1" opens
      // Hebrews 7:1) while the page keeps the printer's spelling.
      final canonical = VerseBookAliases.canonical(book) ?? book;
      final reference = '$canonical $numbers';

      // NOTE: the recognizer must live on the leaf spans, not the parent:
      // Flutter's hit test only consults the deepest span under the
      // pointer, so a parent-only recognizer never fires.
      final recognizer = recognizerBuilder?.call(reference);
      spans.add(TextSpan(
        style: referenceStyle ?? defaultStyle,
        children: [
          TextSpan(text: book, recognizer: recognizer),
          TextSpan(text: ' ', recognizer: recognizer),
          TextSpan(
            text: printedNumbers,
            style: numberStyle,
            recognizer: recognizer,
          ),
        ],
      ));

      lastMatchEnd = match.end;
    }

    if (lastMatchEnd < text.length) {
      spans.add(TextSpan(
        text: text.substring(lastMatchEnd),
        style: defaultStyle,
      ));
    }

    return spans;
  }
}
