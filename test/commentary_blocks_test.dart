import 'package:flutter_test/flutter_test.dart';
import 'package:the_blessed_bible/utils/commentary_blocks.dart';

List<CommentaryBlock> _definitions(String text) => parseCommentaryBlocks(text)
    .where((b) => b.kind == CommentaryBlockKind.definition)
    .toList();

void main() {
  group('commentary blocks', () {
    test('splits a word study into headword and gloss', () {
      final blocks = parseCommentaryBlocks(
        'gave--Greek, "apportioned"; assigned as his portion.\n\n'
        'tenth ... of all--namely, the booty taken.',
      );
      expect(blocks, hasLength(2));
      expect(blocks[0].kind, CommentaryBlockKind.definition);
      expect(blocks[0].term, 'gave');
      expect(blocks[0].language, 'Greek');
      expect(blocks[0].text, '“apportioned”; assigned as his portion.');
      expect(blocks[1].term, 'tenth … of all');
      expect(blocks[1].text, contains('booty'));
    });

    test('keeps a term that spans an ellipsis intact', () {
      final definitions = _definitions(
        'carnal ... endless--mutually contrasted. As "form" and "power" are opposed.',
      );
      expect(definitions.single.term, 'carnal … endless');
      expect(definitions.single.text, contains('mutually contrasted'));
    });

    test('a sentence after the headword belongs to its explanation', () {
      final definitions = _definitions(
        'God--the name of the Supreme Being. It is expressive of omnipotent power.',
      );
      expect(definitions.single.term, 'God');
      expect(definitions.single.text,
          'the name of the Supreme Being. It is expressive of omnipotent power.');
    });

    test('never leaves a literal double hyphen on screen', () {
      final blocks = parseCommentaryBlocks(
        'The law was weak through the flesh -- not through any fault of its own.',
      );
      expect(blocks.single.text, isNot(contains('--')));
      expect(blocks.single.text, contains('—'));
    });

    test('prose in a later paragraph stays separate from a word study', () {
      final blocks = parseCommentaryBlocks(
        'gave--Greek, "apportioned"; assigned as his portion.\n\n'
        'Abraham gave him the tenth of all.',
      );
      expect(blocks, hasLength(2));
      expect(blocks[0].kind, CommentaryBlockKind.definition);
      expect(blocks[0].text, isNot(contains('Abraham')));
      expect(blocks[1].kind, CommentaryBlockKind.paragraph);
      expect(blocks[1].text, contains('Abraham'));
    });

    test('a short unpunctuated line is a heading', () {
      final blocks = parseCommentaryBlocks('The Proclamation of the Advent');
      expect(blocks.single.kind, CommentaryBlockKind.heading);
    });

    test('a wall imported without breaks is split into readable blocks', () {
      final sentences = [
        for (var i = 0; i < 40; i++) 'Sentence number $i carries the argument.'
      ];
      final blocks = parseCommentaryBlocks(sentences.join(' '));

      expect(blocks.length, greaterThan(1));
      expect(
          blocks.every((b) => b.kind == CommentaryBlockKind.paragraph), isTrue);
      expect(blocks.first.text, startsWith('Sentence number 0 '));
      expect(blocks.last.text, contains('Sentence number 39 '));
      expect(blocks.every((b) => b.text.length <= 700), isTrue,
          reason: 'a block is still a wall of text');
    });

    test('running prose stays prose and keeps paragraph breaks', () {
      final blocks = parseCommentaryBlocks(
        'The overthrow of Absalom did not at once bring peace.\n\n'
        'So large a part of the nation had joined in revolt.',
      );
      expect(blocks, hasLength(2));
      expect(
          blocks.every((b) => b.kind == CommentaryBlockKind.paragraph), isTrue);
    });
  });
}
