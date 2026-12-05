// Guards the shipped commentary pack. Part of it is OCR text scanned from
// 1890s printings; tool/clean_commentary.py repairs that damage, and these
// assertions keep the machine-repairable artifacts from creeping back in on the
// next import of a source book.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_blessed_bible/models/commentary_work.dart';
import 'package:the_blessed_bible/utils/commentary_blocks.dart';
import 'package:the_blessed_bible/utils/isolate_parsers.dart';
import 'package:the_blessed_bible/utils/passage.dart';
import 'package:the_blessed_bible/utils/prose.dart';
import 'package:the_blessed_bible/utils/verse_aliases.dart';
import 'package:the_blessed_bible/utils/verse_linker.dart';

void main() {
  final data = jsonDecode(
    File('assets/commentary/commentary.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final entries =
      (data['entries'] as List<dynamic>).cast<Map<String, dynamic>>();

  String textOf(Map<String, dynamic> entry) => entry['text'] as String;

  String label(Map<String, dynamic> entry) {
    final scope = entry['scope'] as Map<String, dynamic>;
    return '${entry['id']} (${entry['source']} '
        '${scope['book']} ${scope['chapter']}:${scope['verse']})';
  }

  test('entry count matches the header', () {
    expect(data['count'], entries.length);
    expect(entries.length, greaterThan(4000),
        reason: 'the pack should not lose whole source books');
    for (final entry in entries) {
      expect(textOf(entry).trim(), isNotEmpty, reason: label(entry));
      expect(textOf(entry), textOf(entry).trim(), reason: label(entry));
    }
  });

  test('no HTML entities or scanner noise characters', () {
    final entity = RegExp(r'&(?:amp|gt|lt|quot|nbsp|#\d+);');
    final noise = RegExp(r'[\\|^~`¦●○◆•™©®«»¬]');
    for (final entry in entries) {
      final text = textOf(entry);
      expect(entity.hasMatch(text), isFalse, reason: label(entry));
      expect(noise.hasMatch(text), isFalse, reason: label(entry));
    }
  });

  test('no Project Gutenberg or printing furniture', () {
    final pageRange = RegExp(r'\[\s*\d{1,4}\s*[-–]\s*\d{1,4}\s*\]');
    const markers = [
      'PROJECT GUTENBERG',
      'Updated editions will replace',
      'Transcriber',
      'This chapter is based',
      'REVIEW AND HERALD',
      'Copyright',
      'ARTIST',
      '=NOTE',
      '**',
      '__',
    ];
    for (final entry in entries) {
      final text = textOf(entry);
      for (final marker in markers) {
        expect(text.contains(marker), isFalse,
            reason: '$marker in ${label(entry)}');
      }
      expect(pageRange.hasMatch(text), isFalse, reason: label(entry));
    }
  });

  test('the app parser reads every entry the cleaner kept', () {
    final parsed = parseCommentaryJson(
      File('assets/commentary/commentary.json').readAsStringSync(),
    );
    // Imports repeat whole paragraphs; the parser keeps the first copy.
    expect(parsed.length, lessThanOrEqualTo(entries.length));
    expect(parsed.length, greaterThan(4000));
    final keys = <String>{};
    for (final entry in parsed) {
      final scope = entry.scope;
      keys.add('${scope.type}|${scope.book}|${scope.chapter}|'
          '${scope.verse}|${entry.source}|${entry.text}');
    }
    expect(keys.length, parsed.length, reason: 'duplicate entries survived');
    expect(parsed.every((e) => e.text.trim().isNotEmpty), isTrue);
    expect(
      parsed.where((e) => e.scope.book == 'Matthew').length,
      greaterThan(100),
      reason: 'a whole source book went missing',
    );
  });

  test('no control characters or stray soft hyphens', () {
    final control = RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]');
    final invisible = RegExp('[\u00ad\u200b\u200c\u200d\ufeff]');
    for (final entry in entries) {
      final text = textOf(entry);
      expect(control.hasMatch(text), isFalse, reason: label(entry));
      expect(invisible.hasMatch(text), isFalse, reason: label(entry));
    }
  });

  test('the shipped study reads as word-study blocks, not a wall', () {
    final jfb = parseGzipCommentaryJson(
      File('assets/commentary/jfb.json.gz').readAsBytesSync(),
    );
    final entry = jfb.firstWhere((e) => e.id == 'jfb_58_007_002');
    final blocks = parseCommentaryBlocks(entry.text);

    expect(blocks[0].term, 'gave');
    expect(blocks[0].language, 'Greek');
    expect(blocks[1].term, 'tenth … of all');
    expect(blocks.every((b) => !b.text.contains('--')), isTrue);
  });

  test('Revelation 10’s repeated sections collapse to one', () {
    final parsed = parseCommentaryJson(
      File('assets/commentary/commentary.json').readAsStringSync(),
    );
    final proclamations = parsed.where((e) =>
        e.scope.book == 'Revelation' &&
        e.scope.chapter == 10 &&
        e.text == 'The Proclamation of the Advent');
    expect(proclamations, hasLength(1));
  });

  test('abbreviated references in the shipped text resolve', () {
    final parsed = PassageRef.parse('Heb 7:1, 10')!;
    expect(parsed.bookName, 'Hebrews');
    expect(parsed.moreVerses, [10]);
    expect(VerseBookAliases.canonical('2Ti'), '2 Timothy');
  });

  test('the packs’ own abbreviations become links to the right verse', () {
    final all = [
      ...parseCommentaryJson(
          File('assets/commentary/commentary.json').readAsStringSync()),
      ...parseGzipCommentaryJson(
          File('assets/commentary/jfb.json.gz').readAsBytesSync()),
    ];
    const samples = {
      'Heb 7:1': 'Hebrews 7:1',
      'Ro 8:3': 'Romans 8:3',
      '2Ti 3:5': '2 Timothy 3:5',
      'Joh 5:26': 'John 5:26',
      'Joh 1:3, 10': 'John 1:3, 10',
    };
    for (final sample in samples.entries) {
      // A word boundary, or "Heb 7:1" would match inside "Heb 7:14".
      final pattern = RegExp('${RegExp.escape(sample.key)}(?!\\d)');
      final entry = all.firstWhere((e) => pattern.hasMatch(e.text));
      final refs = <String>[];
      VerseLinker.parse(entry.text, recognizerBuilder: (reference) {
        refs.add(reference);
        return TapGestureRecognizer();
      });
      // The pack may continue the reference ("2Ti 3:5, 8"); the link still
      // names the sample verse.
      expect(
          refs.any(
              (r) => r == sample.value || r.startsWith('${sample.value}, ')),
          isTrue,
          reason: '${sample.key} in ${entry.id}');
      final parsed = PassageRef.parse(sample.value)!;
      // The canonical form is a full book name, not a leftover alias.
      expect(VerseBookAliases.canonical(parsed.bookName), parsed.bookName,
          reason: sample.value);
      expect(parsed.chapter, greaterThan(0), reason: sample.value);
      expect(parsed.startVerse, greaterThan(0), reason: sample.value);
    }
  });

  test('an entry imported without paragraph breaks is split for reading', () {
    final wall = entries.firstWhere((entry) {
      final text = textOf(entry);
      return !text.contains('\n') &&
          !text.contains('--') &&
          !text.contains('"') &&
          !text.contains("'") &&
          !text.contains('…') &&
          !text.contains('...') &&
          text.length > 1200;
    });
    final text = textOf(wall);
    final blocks = parseCommentaryBlocks(text);

    expect(blocks.length, greaterThan(1), reason: label(wall));
    expect(blocks.every((b) => b.kind == CommentaryBlockKind.paragraph), isTrue,
        reason: label(wall));
    expect(blocks.every((b) => b.text.length <= 700), isTrue,
        reason: 'a block in ${label(wall)} is still a wall');
    // Splitting is display-only: every word survives, in order.
    String wordsOf(String value) =>
        value.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).join(' ');
    // normalizeProse (which ProseText applies) restores the missing space in
    // "B.C."; compare against the text after that same pass.
    expect(wordsOf(blocks.map((b) => b.text).join(' ')),
        wordsOf(normalizeProse(text)),
        reason: label(wall));
  });

  test('sources fold into the volumes the library shelves', () {
    final works = buildCommentaryWorks(parseCommentaryJson(
      File('assets/commentary/commentary.json').readAsStringSync(),
    ));
    final titles = works.map((w) => w.title).toSet();

    // An import that puts its verse range in the source must not produce a
    // hundred one-verse volumes again.
    for (final title in titles) {
      expect(title, isNot(contains(RegExp(r'\(\s*\d'))), reason: title);
      expect(title.endsWith(')'), isFalse, reason: title);
    }
    expect(
      titles,
      containsAll([
        'The Desire of Ages',
        'Prophets and Kings',
        'Patriarchs and Prophets',
        'The Acts of the Apostles',
        'Daniel and the Revelation',
        'The Book of Hebrews',
        'Waggoner on Romans',
        'The Glad Tidings',
      ]),
    );
    expect(
      titles.where((t) => t.startsWith('Daniel and the Revelation')).length,
      1,
    );
    final daniel =
        works.firstWhere((w) => w.title == 'Daniel and the Revelation');
    expect(daniel.books, ['Daniel', 'Revelation']);
    // Repeated sections were imported more than once; the unique count is
    // lower than the raw shelf count but still a whole volume.
    expect(daniel.entryCount, greaterThan(250));
  });
}
