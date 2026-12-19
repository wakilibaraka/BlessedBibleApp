// The Verse of the Day card, driven from the shipped commentary packs.
//
// These tests do not use commentary fixtures: the pool, the excerpt and the
// card are built from assets/commentary/commentary.json + jfb.json.gz through
// the app's own providers, so what is asserted is close to what a reader sees
// on Home. The Bible text comes from a stand-in holding exactly the verses the
// packs comment on (the real KJV lives in a sqflite database a widget test
// cannot open); pool membership and rotation are therefore unchanged.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_blessed_bible/data/local_storage/preferences_service.dart';
import 'package:the_blessed_bible/data/models/bible_model.dart';
import 'package:the_blessed_bible/data/models/home_data.dart';
import 'package:the_blessed_bible/data/let_read.dart';
import 'package:the_blessed_bible/l10n/l10n.dart';
import 'package:the_blessed_bible/models/commentary_entry.dart';
import 'package:the_blessed_bible/state/bible_provider.dart';
import 'package:the_blessed_bible/state/commentary_provider.dart';
import 'package:the_blessed_bible/state/home_provider.dart';
import 'package:the_blessed_bible/theme/app_theme.dart';
import 'package:the_blessed_bible/ui/screens/home_screen.dart';
import 'package:the_blessed_bible/ui/widgets/votd_reflection.dart';
import 'package:the_blessed_bible/utils/isolate_parsers.dart';
import 'package:the_blessed_bible/utils/prose.dart';

/// The pool's floor: anything shorter is a pointer or a clipped line.
const _minExcerpt = 200;

/// An excerpt that is nothing but a cross-reference ("Job 37:10.", "(Ec 9:2).").
final _pointerOnly = RegExp(
    r'^\s*\(?\s*(?:[1-3]\s?)?[A-Z][A-Za-z]*\.?\s*\d+:\d+(?:[-–]\d+)?\s*\)?\.?\s*$');

class _PackCommentary extends CommentaryNotifier {
  _PackCommentary(this.entries);
  final List<CommentaryEntry> entries;

  @override
  Future<List<CommentaryEntry>> build() async => entries;
}

/// Every verse the packs comment on, so the pool keeps the same verses the
/// app keeps (a missing verse drops its reference).
class _PacksBible extends BibleNotifier {
  _PacksBible(this.entries);
  final List<CommentaryEntry> entries;

  @override
  BibleState build() {
    final byBook = <String, Map<int, Set<int>>>{};
    for (final entry in entries) {
      final scope = entry.scope;
      if (scope.type != 'verse' ||
          scope.book == null ||
          scope.chapter == null ||
          scope.verse == null) {
        continue;
      }
      byBook
          .putIfAbsent(scope.book!, () => {})
          .putIfAbsent(scope.chapter!, () => <int>{})
          .add(scope.verse!);
    }
    return BibleState(books: [
      for (final book in byBook.entries)
        BibleBook(name: book.key, abbreviation: book.key, chapters: [
          for (final chapter in book.value.entries)
            BibleChapter(
              number: chapter.key,
              verses: [
                for (final verse in chapter.value.toList()..sort())
                  BibleVerse(
                      number: verse,
                      text: 'KJV text for ${book.key} ${chapter.key}:$verse'),
              ],
            ),
        ]),
    ]);
  }
}

/// No published VOTD overrides: the tests exercise the bundled rotation.
class _NoOverrides extends VotdOverrideNotifier {
  @override
  Future<Map<String, String>> build() async => {};
}

late List<CommentaryEntry> _pack;

Future<ProviderContainer> _realContainer({
  Map<String, Object> prefs = const {},
  bool autoDispose = true,
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final service = PreferencesService(await SharedPreferences.getInstance());
  final container = ProviderContainer(overrides: [
    preferencesProvider.overrideWithValue(service),
    commentaryProvider.overrideWith(() => _PackCommentary(_pack)),
    bibleProvider.overrideWith(() => _PacksBible(_pack)),
    votdOverrideProvider.overrideWith(_NoOverrides.new),
  ]);
  // Widget tests dispose in the body: a provider timer outlives a tearDown.
  if (autoDispose) addTearDown(container.dispose);
  await container.read(commentaryProvider.future);
  return container;
}

/// Ignore whitespace introduced when excerpts join sentences around pauses.
String _comparable(String text) => text
    .replaceAll(RegExp(r'\s*\.{2,}\s*'), ' \u2026 ')
    .replaceAll(RegExp(r'\s*--\s*'), '--')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

String _todayKey(DateTime day) => '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

/// The excerpt is a real, whole reflection on that verse: long enough, not a
/// pointer, and a prefix of one of the pack's own entries for the reference.
void _expectRealReflection(List<CommentaryEntry> pack, VerseOfTheDay votd) {
  final excerpt = votd.commentarySnippet;
  expect(excerpt, isNotNull, reason: '${votd.reference} has no reflection');
  expect(excerpt!.trim(), isNotEmpty,
      reason: '${votd.reference} shows a blank reflection');
  expect(excerpt.length, greaterThanOrEqualTo(_minExcerpt),
      reason: '${votd.reference} shows only ${excerpt.length} characters: '
          '"$excerpt"');
  expect(_pointerOnly.hasMatch(excerpt), isFalse,
      reason: '${votd.reference} shows a bare cross-reference: "$excerpt"');
  expect(RegExp(r'[.!?]"$|[.!?]$').hasMatch(excerpt.trim()), isTrue,
      reason: '${votd.reference} ends mid-sentence: "$excerpt"');

  final opening = _comparable(excerpt);
  final belongs = pack.any((entry) {
    final scope = entry.scope;
    if (scope.type != 'verse') return false;
    if ('${scope.book} ${scope.chapter}:${scope.verse}' != votd.reference) {
      return false;
    }
    final body = _comparable(
        normalizeProse(entry.text).replaceAll('**', '').replaceAll('__', ''));
    return body.startsWith(opening);
  });
  if (!belongs) {
    // ignore: avoid_print
    print('MISMATCH ${votd.reference}\nEXCERPT: $opening');
    for (final e in pack.where((e) =>
        e.scope.type == 'verse' &&
        '${e.scope.book} ${e.scope.chapter}:${e.scope.verse}' ==
            votd.reference)) {
      // ignore: avoid_print
      print(
          'ENTRY: ${_comparable(normalizeProse(e.text).replaceAll('**', '').replaceAll('__', ''))}');
    }
  }
  expect(belongs, isTrue,
      reason: 'the excerpt does not belong to ${votd.reference}');
}

void main() {
  setUpAll(() {
    _pack = [
      ...parseCommentaryJson(
          File('assets/commentary/commentary.json').readAsStringSync()),
      ...parseGzipCommentaryJson(
          File('assets/commentary/jfb.json.gz').readAsBytesSync()),
    ];
  });

  test('today\'s card carries real verse-level commentary from the packs',
      () async {
    final container = await _realContainer();
    final votd = container.read(homeProvider).verseOfTheDay;
    final pool = container.read(votdPoolProvider);

    expect(pool, isNotEmpty);
    expect(pool.map((v) => v.reference), contains(votd.reference),
        reason: 'the card must show a verse from the shipped rotation');
    _expectRealReflection(_pack, votd);

    // ignore: avoid_print
    print('\nTODAY ${votd.reference}\n${votd.commentarySnippet}\n');
  });

  test('every day of a week shows a real reflection on its own verse',
      () async {
    final container = await _realContainer();
    final pool = container.read(votdPoolProvider);

    final refs = <String>{};
    for (var i = 0; i < 7; i++) {
      final day = DateTime(2026, 12, 15 + i);
      final votd = verseForDay(pool, day);
      _expectRealReflection(_pack, votd);
      refs.add(votd.reference);
      // ignore: avoid_print
      print('${_todayKey(day)} ${votd.reference}\n  '
          '${votd.commentarySnippet}\n');
    }
    expect(refs, hasLength(7), reason: 'a week must not repeat a verse');
  });

  test('a stale short excerpt in storage is recomputed, not shown', () async {
    final today = DateTime.now();
    final container = await _realContainer(prefs: {
      // What the pre-fix build cached under the old key, for today.
      'daily_cache_votd': jsonEncode({
        'reference': 'Job 21:26',
        'text': 'They shall lie down alike in the dust.',
        'commentarySnippet': '(Ec 9:2).',
        '_dateKey': _todayKey(today),
      }),
    });

    final votd = container.read(homeProvider).verseOfTheDay;
    expect(votd.commentarySnippet, isNot('(Ec 9:2).'),
        reason: 'the stale excerpt must not be displayed');
    expect(votd.reference, isNot('Job 21:26'));
    expect(votd.commentarySnippet!.length, greaterThanOrEqualTo(_minExcerpt));
    _expectRealReflection(_pack, votd);
  });

  testWidgets('the Home card renders that reflection in full', (tester) async {
    final container = await _realContainer(autoDispose: false);
    final votd = container.read(homeProvider).verseOfTheDay;

    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.lightTheme(14),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const HomeScreen(),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));

    final card = tester.widget<VotdReflection>(find.byType(VotdReflection));
    expect(card.excerpt, votd.commentarySnippet,
        reason: 'the card must show the excerpt the pool built');
    expect(card.excerpt.length, greaterThanOrEqualTo(_minExcerpt));

    final paragraph = tester.renderObject<RenderParagraph>(find.descendant(
      of: find.byType(VotdReflection),
      matching: find.byType(RichText),
    ));
    expect(paragraph.didExceedMaxLines, isFalse,
        reason: 'the reflection is cut off instead of shown whole');
    expect(paragraph.text.toPlainText(), card.excerpt,
        reason: 'the rendered reflection differs from the excerpt');

    // A provider schedules tomorrow's rollover; it is cancelled by disposal,
    // which has to happen inside the test body rather than in a tearDown.
    await tester.pumpWidget(const SizedBox());
    container.dispose();
  });
}
