// Guards the shipped commentary pack. Part of it is OCR text scanned from
// 1890s printings; tool/clean_commentary.py repairs that damage, and these
// assertions keep the machine-repairable artifacts from creeping back in on the
// next import of a source book.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/painting.dart';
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

  test('both packs stay within the budget for unlinked citation shapes', () {
    final packs = [
      parseCommentaryJson(
          File('assets/commentary/commentary.json').readAsStringSync()),
      parseGzipCommentaryJson(
          File('assets/commentary/jfb.json.gz').readAsBytesSync()),
    ];
    // Count citation-shaped text, not just links: adding new entries must
    // not hide lost coverage in existing ones. The budget includes prose
    // lookalikes and books we do not ship, so it is not a target of zero.
    final citation = RegExp(r'\b[A-Za-z][A-Za-z.]*\s+\d{1,3}:\d{1,3}\b');
    final counts = <int>[];
    for (final pack in packs) {
      var misses = 0;
      final tap = TapGestureRecognizer();
      try {
        for (final entry in pack) {
          var offset = 0;
          final ranges = <({int start, int end})>[];
          for (final span in VerseLinker.parse(entry.text,
              scopeBook: entry.scope.book,
              scopeChapter: entry.scope.chapter,
              semanticLabel: (reference) => reference,
              recognizerBuilder: (_) => tap)) {
            final end =
                offset + span.toPlainText(includeSemanticsLabels: false).length;
            if (span is TextSpan && span.recognizer != null) {
              ranges.add((start: offset, end: end));
            }
            offset = end;
          }
          misses += citation
              .allMatches(entry.text)
              .where(
                  (m) => !ranges.any((r) => r.end >= m.end && r.start < m.end))
              .length;
        }
      } finally {
        tap.dispose();
      }
      counts.add(misses);
    }
    expect(counts, [lessThanOrEqualTo(95), lessThanOrEqualTo(89)]);
  });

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

  test('the re-imported entries carry no scanner damage', () {
    // docs/commentary_reimport_needed.md tracked 22 entries whose scan had
    // turned whole words into character soup. They were re-imported from clean
    // editions of their source volumes, so the damage must not come back.
    const reimported = [
      'c_da_0089988b',
      'c_da_5966d52c',
      'c_da_991f644d',
      'c_da_b8569e76',
      'c_th_06e5090d',
      'c_th_0b0e7ca6',
      'c_th_19b5452b',
      'c_th_30d6af90',
      'c_th_4b11de6c',
      'c_th_4f247427',
      'c_th_813190cb',
      'c_th_8249134f',
      'c_th_aabd1822',
      'c_th_b2ec8589',
      'c_th_b5fb54fd',
      'c_th_bb4f744e',
      'c_th_bd6b5d00',
      'c_th_c286c1e2',
      'c_th_cb2a8dfb',
      'c_th_34f3950a',
      'c_pa_81440772',
      'c_pa_e07d5c12',
    ];
    const damage = [
      's,coinmg',
      'ha4',
      'r;uii',
      'i.vcvy',
      'will.be',
      'th.at.it',
      'decided,change',
      'j:o ',
      'v;kn',
      'wha;t',
      'Ik.LisLij',
      'JF,v',
      'ItJ.sjjmtten',
      'H:s work',
      'Heb.n',
      'eWs.Jl',
      'slept1',
      'h.ng" Co.',
      'Beginning,s',
      's\u00a3olje',
      'F\u00a3d of Days',
      'e.JI',
      'merv;J',
      'io:S',
      'fR.V. 182',
      '\u00a326.36',
      'p.p.P.a.',
      'meena',
      'ccliaieiaiet',
      'falK-r',
      'Jairrio',
      'dymr;',
      'Canawas',
      'fJICODEMUS',
      'fast hdld',
      'warringagainst',
      'enricliing',
      'Everythingwas',
      'fulfilled hfe',
      'twinkling of ah eye',
      'Page in.',
      'tne entire',
    ];
    final byId = {for (final entry in entries) entry['id']: entry};
    for (final id in reimported) {
      final entry = byId[id];
      expect(entry, isNotNull, reason: '$id went missing');
      final text = textOf(entry!);
      for (final fragment in damage) {
        expect(text.contains(fragment), isFalse, reason: '$fragment in $id');
      }
      // A word with listing punctuation or a price glyph welded into it is the
      // signature of the old scan ("j:o", "i;vcvy").
      final soup = RegExp(r'[A-Za-z][;:\u00a3$]{1,2}[A-Za-z]{1,3}\b');
      expect(soup.hasMatch(text), isFalse, reason: 'scanner soup in $id');
      // Each entry still opens with a capital and closes a sentence.
      expect(text.trimLeft(), matches(RegExp(r'^[A-Z\u201c"]')));
      expect(text.trimRight(), matches(RegExp(r'[.!?\u201d"]$')));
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
