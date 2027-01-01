import 'package:flutter_test/flutter_test.dart';
import 'package:the_blessed_bible/models/commentary_entry.dart';
import 'package:the_blessed_bible/models/study_content_category.dart';
import 'package:the_blessed_bible/utils/word_study.dart';

CommentaryEntry _entry(String id, String text, {String source = 'JFB'}) =>
    CommentaryEntry(
      id: id,
      author: 'Author',
      source: source,
      scope: CommentaryScope(type: 'verse', book: 'Hebrews', chapter: 7),
      text: text,
      category: StudyContentCategory.commentary,
    );

void main() {
  group('word study terms', () {
    test('extracts terms and glosses from definition blocks only', () {
      final terms = wordStudyTermsFor([
        _entry(
          'a',
          'The law was weak through the flesh.\n\n'
              'gave--Greek, "apportioned"; assigned as his portion.\n\n'
              'tenth ... of all--namely, the booty taken.',
        ),
      ]);

      expect(terms.map((t) => t.term), ['gave', 'tenth … of all']);
      expect(terms.first.language, 'Greek');
      expect(terms.first.gloss, '“apportioned”; assigned as his portion.');
      expect(terms.first.source, 'JFB');
    });

    test('deduplicates by term name across entries, keeping the first gloss',
        () {
      final terms = wordStudyTermsFor([
        _entry('a', 'gave--first gloss.', source: 'JFB'),
        _entry('b', 'Gave--second gloss.', source: 'Other'),
      ]);

      expect(terms, hasLength(1));
      expect(terms.single.gloss, 'first gloss.');
      expect(terms.single.source, 'JFB');
    });

    test('hasCommentaryProse is false only when an entry is all definitions',
        () {
      expect(hasCommentaryProse('gave--first gloss.'), isFalse);
      expect(hasCommentaryProse('Prose first.\n\ngave--a gloss.'), isTrue);
    });
  });

  group('Strong\'s matching', () {
    const tagged =
        'In the beginning[H7225] God[H430] created[H1254][H853] the heaven[H8064].';

    test('parses words and multiple tags from a tagged verse', () {
      final words = strongsWordsInVerse(tagged);
      expect(words['beginning'], ['H7225']);
      expect(words['created'], ['H1254', 'H853']);
      expect(words['heaven'], ['H8064']);
      expect(words['the'], isNull);
    });

    test('maps a term to the ids of its words in the verse', () {
      final words = strongsWordsInVerse(tagged);
      expect(strongsIdsForTerm('created', words), ['H1254', 'H853']);
      expect(strongsIdsForTerm('beginning', words), ['H7225']);
      expect(strongsIdsForTerm('unknown', words), isEmpty);
    });

    test('ignores one-letter words when matching', () {
      final words = strongsWordsInVerse('a[H1] beginning[H7225]');
      expect(strongsIdsForTerm('a beginning', words), ['H7225']);
    });
  });
}
