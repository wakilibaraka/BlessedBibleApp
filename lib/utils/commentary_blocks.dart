import 'prose.dart';

/// One display block of a commentary entry.
///
/// The packs were typeset for print: a verse study is a run of
/// `headword--explanation` paragraphs, not flowing prose. Rendering that as
/// paragraphs left readers staring at `gave--Greek, "apportioned"`.
enum CommentaryBlockKind { paragraph, definition, heading }

class CommentaryBlock {
  const CommentaryBlock.paragraph(this.text)
      : kind = CommentaryBlockKind.paragraph,
        term = null,
        language = null;

  const CommentaryBlock.definition({
    required this.term,
    required this.text,
    this.language,
  }) : kind = CommentaryBlockKind.definition;

  const CommentaryBlock.heading(this.text)
      : kind = CommentaryBlockKind.heading,
        term = null,
        language = null;

  final CommentaryBlockKind kind;

  /// Paragraph or heading text; the gloss for a definition.
  final String text;

  /// Headword of a definition ("gave", "carnal … endless").
  final String? term;

  /// "Greek" or "Hebrew" when the source names the language it explains.
  final String? language;

  CommentaryBlock withGloss(String gloss) => CommentaryBlock.definition(
        term: term,
        text: gloss,
        language: language,
      );
}

/// Splits a commentary entry into paragraphs, headings and word definitions.
///
/// Only structure the source already carries is used: blank lines, sentence
/// ends and the `word--gloss` convention. Running prose is never re-broken on
/// guesswork, so a plain 1,400-character paragraph stays one paragraph.
List<CommentaryBlock> parseCommentaryBlocks(String raw,
    {bool stopAtFirstNonDefinition = false}) {
  final blocks = <CommentaryBlock>[];
  for (final paragraph in proseParagraphs(raw)) {
    _parseParagraph(paragraph, blocks,
        stopAtFirstNonDefinition: stopAtFirstNonDefinition);
    if (stopAtFirstNonDefinition &&
        blocks.any((b) => b.kind != CommentaryBlockKind.definition)) {
      break;
    }
  }
  return blocks;
}

/// Fast check used on long chapter lists: stop at the first heading or prose
/// block instead of parsing the whole entry.
bool hasCommentaryProseFast(String raw) =>
    parseCommentaryBlocks(raw, stopAtFirstNonDefinition: true)
        .any((block) => block.kind != CommentaryBlockKind.definition);

final RegExp _sentenceBreak =
    RegExp(r'(?<=[.!?])\s+(?=[A-Z0-9"“(\u2018\u201c])');

/// Print-era entries imported without their paragraph breaks arrive as one
/// 1,400-character run. Break those into readable blocks at sentence ends; a
/// paragraph the source itself broke stays exactly as it is.
const int _proseBlockLimit = 480;
final RegExp _languageLead = RegExp(r'^(Greek|Hebrew)\s*,\s*');

void _parseParagraph(String paragraph, List<CommentaryBlock> blocks,
    {bool stopAtFirstNonDefinition = false}) {
  if (_isHeading(paragraph)) {
    blocks.add(CommentaryBlock.heading(typographicProse(paragraph)));
    return;
  }

  final firstBlockInParagraph = blocks.length;
  var pending = StringBuffer();
  void flush() {
    final text = pending.toString().trim();
    pending = StringBuffer();
    if (text.isNotEmpty) blocks.add(CommentaryBlock.paragraph(text));
  }

  for (final sentence in paragraph.split(_sentenceBreak)) {
    final definition = _asDefinition(sentence);
    if (definition == null) {
      // A sentence after a headword belongs to that headword's explanation
      // ("God--the name… It is expressive of omnipotent power…").
      if (blocks.length > firstBlockInParagraph &&
          blocks.last.kind == CommentaryBlockKind.definition) {
        blocks[blocks.length - 1] = blocks.last.withGloss(
          '${blocks.last.text} ${typographicProse(sentence)}',
        );
      } else {
        if (stopAtFirstNonDefinition) {
          flush();
          blocks.add(CommentaryBlock.paragraph(typographicProse(sentence)));
          return;
        }
        pending.write(typographicProse(sentence));
        pending.write(' ');
        if (pending.length >= _proseBlockLimit) flush();
      }
      continue;
    }
    flush();
    blocks.add(definition);
  }
  flush();
}

/// A short, unpunctuated paragraph is a title in the source's typesetting
/// ("The Proclamation of the Advent").
bool _isHeading(String paragraph) {
  final text = paragraph.trim();
  if (text.length > 60 || text.contains('--')) return false;
  if (text.endsWith('.') ||
      text.endsWith(',') ||
      text.endsWith(';') ||
      text.endsWith(':') ||
      text.endsWith('!') ||
      text.endsWith('?')) {
    return false;
  }
  return RegExp(r'^[A-Z]').hasMatch(text) && text.split(' ').length <= 9;
}

final RegExp _spacedEllipsis = RegExp(r'\s\.\.\.\s');
final RegExp _sentenceStart = RegExp(r'\.\s+[A-Z]');

CommentaryBlock? _asDefinition(String sentence) {
  // Collapse the ellipsis first so "tenth ... of all" is not mistaken for a
  // sentence end when the headword is length-checked below.
  final normalized = sentence.replaceAll(_spacedEllipsis, ' … ');
  final marker = normalized.indexOf('--');
  if (marker <= 0) return null;

  final term = normalized.substring(0, marker).trim();
  if (term.isEmpty || term.length > 48) return null;
  // A headword is a word or short phrase, not a whole clause that happens to
  // sit before a dash ("The law was weak through the flesh -- not…").
  if (term.split(RegExp(r'\s+')).length > 6) return null;
  if (term.endsWith('.') || _sentenceStart.hasMatch(term)) return null;
  if (!RegExp(r'^[A-Za-z"“\u2018\u201c]').hasMatch(term)) return null;

  var gloss = normalized.substring(marker + 2).trim();
  if (gloss.isEmpty) return null;

  String? language;
  final lead = _languageLead.firstMatch(gloss);
  if (lead != null) {
    language = lead.group(1);
    gloss = gloss.substring(lead.end);
  }

  return CommentaryBlock.definition(
    term: typographicProse(term),
    text: typographicProse(gloss),
    language: language,
  );
}
