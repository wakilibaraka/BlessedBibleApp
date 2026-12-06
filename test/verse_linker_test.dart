import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_blessed_bible/utils/verse_linker.dart';

void main() {
  group('VerseLinker', () {
    test('parses single simple reference', () {
      final spans = VerseLinker.parse("In the beginning, Genesis 1:1 says...");
      expect(spans.length, 3);
      expect((spans[0] as TextSpan).text, "In the beginning, ");
      expect((spans[1] as TextSpan).toPlainText(), "Genesis 1:1");
      expect((spans[2] as TextSpan).text, " says...");
    });

    test('parses reference with numbered book', () {
      final spans = VerseLinker.parse("Read 1 Kings 8:22 for more.");
      expect(spans.length, 3);
      expect((spans[0] as TextSpan).text, "Read ");
      expect((spans[1] as TextSpan).toPlainText(), "1 Kings 8:22");
      expect((spans[2] as TextSpan).text, " for more.");
    });

    test('parses reference with multi-word book name', () {
      final spans = VerseLinker.parse("Go to Song of Solomon 2:1 now.");
      expect(spans.length, 3);
      expect((spans[0] as TextSpan).text, "Go to ");
      expect((spans[1] as TextSpan).toPlainText(), "Song of Solomon 2:1");
      expect((spans[2] as TextSpan).text, " now.");
    });

    test('parses reference with verse range', () {
      final spans = VerseLinker.parse("Look at John 3:16-18.");
      expect(spans.length, 3);
      expect((spans[1] as TextSpan).toPlainText(), "John 3:16-18");
    });

    test('does not falsely match plain times or numbers', () {
      final spans = VerseLinker.parse(
          "I woke up at 3:00 and saw 10:45 on the clock. Then I read 4:5.");
      // It should not find any matches, so it returns 1 span with the whole text.
      expect(spans.length, 1);
      expect((spans[0] as TextSpan).text,
          "I woke up at 3:00 and saw 10:45 on the clock. Then I read 4:5.");
    });

    test('multiple references in one string', () {
      final spans = VerseLinker.parse("See Genesis 1:1 and Revelation 22:21.");
      expect(spans.length,
          5); // "See ", "Genesis 1:1", " and ", "Revelation 22:21", "."
      expect((spans[1] as TextSpan).toPlainText(), "Genesis 1:1");
      expect((spans[3] as TextSpan).toPlainText(), "Revelation 22:21");
    });

    test('parses chapter-only references', () {
      final spans = VerseLinker.parse("Read Genesis 1 today.");
      expect(spans.length, 3);
      expect((spans[1] as TextSpan).toPlainText(), "Genesis 1");
      // Book and numbers stay in separate child spans for split styling.
      final ref = spans[1] as TextSpan;
      expect(ref.children!.length, 3);
      expect((ref.children![0] as TextSpan).text, "Genesis");
      expect((ref.children![2] as TextSpan).text, "1");
    });

    test('parses cross-chapter ranges whole', () {
      final spans = VerseLinker.parse("See Genesis 1:1-3:24 for context.");
      expect(spans.length, 3);
      expect((spans[1] as TextSpan).toPlainText(), "Genesis 1:1-3:24");
    });

    test('chapter-only does not swallow surrounding text', () {
      final spans = VerseLinker.parse("Psalm 23 is beloved.");
      // No leading span when the text starts with the reference.
      expect(spans.length, 2);
      expect((spans[0] as TextSpan).toPlainText(), "Psalm 23");
      expect((spans[1] as TextSpan).text, " is beloved.");
    });
  });

  group('VerseLinker print forms', () {
    List<String> refs(String text, {String? scopeBook, int? scopeChapter}) {
      final found = <String>[];
      VerseLinker.parse(
        text,
        scopeBook: scopeBook,
        scopeChapter: scopeChapter,
        recognizerBuilder: (reference) {
          found.add(reference);
          return TapGestureRecognizer();
        },
      );
      return found;
    }

    test('links the abbreviations the packs print', () {
      expect(refs('Is. 53:2 speaks of him.'), ['Isaiah 53:2']);
      expect(refs('1 Sam. 2:30 and 2 Sam. 5:10'),
          ['1 Samuel 2:30', '2 Samuel 5:10']);
      expect(refs('1 Chron. 2:7; 2 Chron. 20:7'),
          ['1 Chronicles 2:7', '2 Chronicles 20:7']);
      expect(refs('2 Thess. 2:15'), ['2 Thessalonians 2:15']);
      expect(refs('Cant. 2:11-13'), ['Song of Solomon 2:11-13']);
    });

    test('links an ambiguous print form to its usual book', () {
      expect(refs('Jud 20:28'), ['Judges 20:28']);
      expect(refs('Cor. 15:52'), ['1 Corinthians 15:52']);
    });

    test('an entry scoped to Jude resolves Jud to Jude', () {
      expect(refs('see Jud 1:17-23', scopeBook: 'Jude'), ['Jude 1:17-23']);
    });

    test('resolves chapter-only citations against the scope', () {
      expect(refs('as in chapter 7 the prophet saw', scopeBook: 'Daniel'),
          ['Daniel 7']);
      expect(refs('as in chap. 7:24 it is written', scopeBook: 'Daniel'),
          ['Daniel 7:24']);
    });

    test('resolves verse-only citations against the scoped chapter', () {
      expect(
          refs('the stone of verse 44 is named',
              scopeBook: 'Daniel', scopeChapter: 2),
          ['Daniel 2:44']);
      expect(
          refs('verses 41-43 describe it',
              scopeBook: 'Daniel', scopeChapter: 2),
          ['Daniel 2:41-43']);
    });

    test('leaves book-less citations plain without a scope', () {
      expect(refs('as in chapter 7 the prophet saw'), isEmpty);
      expect(refs('the stone of verse 44', scopeBook: 'Daniel'), isEmpty);
    });

    test('keeps the printed wording and the printed dot', () {
      final spans = VerseLinker.parse('See Jud 20:28 for this.');
      expect((spans[1] as TextSpan).toPlainText(), 'Jud 20:28');
      final dotted = VerseLinker.parse('See Is. 53:2 for this.');
      expect((dotted[1] as TextSpan).toPlainText(), 'Is. 53:2');
    });

    test('repairs a footnote digit or glyph fused to the book', () {
      expect(refs('1Matt. 26:48'), ['Matthew 26:48']);
      expect(refs('JLuke 23:34'), ['Luke 23:34']);
      expect(refs('1 Kin. 21:8'), ['1 Kings 21:8']);
      expect(refs('Rorn. 5:1'), ['Romans 5:1']);
      expect(refs('IPS. 119:165'), ['Psalms 119:165']);
      expect(refs('1 Rom. 8:3'), ['Romans 8:3']);
    });

    test('a digit that still names a real book is not stripped', () {
      expect(refs('2 John 1:9'), ['2 John 1:9']);
      // Either epistle fits this chapter, so it stays plain text.
      expect(refs('2John 1:9'), isEmpty);
      // No epistle runs this long, so the digit is damage.
      expect(refs('2John 15:10'), ['John 15:10']);
      expect(refs('1John 13:27'), ['John 13:27']);
    });

    test('books the app does not carry are never linked', () {
      expect(refs('Enoch 60:13'), isEmpty);
      expect(refs('Wisdom 13:15'), isEmpty);
      expect(refs('2 Esdras 7:26'), isEmpty);
    });

    test('a bare verse uses the chapter the entry itself names', () {
      expect(
          refs('as Hebrews 9:24 says, the figure is true. [Verse 26]',
              scopeBook: 'Hebrews'),
          ['Hebrews 9:24', 'Hebrews 9:26']);
      // Without a scope the earlier reference supplies the book too.
      expect(
          refs('as Romans 8:3 says. [Verse 5]'), ['Romans 8:3', 'Romans 8:5']);
      // No chapter anywhere in the text: left alone rather than guessed.
      expect(refs('the figure is true. [Verse 26]', scopeBook: 'Hebrews'),
          isEmpty);
      expect(refs('in chapter 8 the argument turns'), isEmpty,
          reason: 'a book-less chapter with no book anywhere cannot resolve');
    });

    test('margin notes are not citations', () {
      expect(refs('Num. 12:1, Rev. [Ver. 1]'), ['Numbers 12:1']);
    });

    test('a book-less chapter:verse names the chapter it prints', () {
      expect(
          refs('this was fulfilled in [chapter 8:8] of the vision',
              scopeBook: 'Revelation', scopeChapter: 7),
          ['Revelation 8:8']);
      // Quoted speech after the number is not a chapter:verse.
      expect(
          refs('evident from verse 47: "The king answered"',
              scopeBook: 'Daniel', scopeChapter: 2),
          ['Daniel 2:47']);
    });

    test('a bare abbreviated chapter is not taken as scripture', () {
      expect(
          refs('(Mosheim, cent. 4, part 2, [chap. 4]',
              scopeBook: 'Daniel', scopeChapter: 7),
          isEmpty);
    });

    test('the damaged spelling stays on the page', () {
      final spans = VerseLinker.parse('See 1Matt. 26:48 now.');
      expect((spans[1] as TextSpan).toPlainText(), '1Matt. 26:48');
    });

    test('a book-less citation never splits a book reference', () {
      expect(refs('Daniel 7 names the chapter', scopeBook: 'Daniel'),
          ['Daniel 7']);
    });
  });
}
