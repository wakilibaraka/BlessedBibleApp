// Regression test: custom (non-bundled) plans must load. Previously
// _loadData ran synchronously inside build() for custom ids (no await
// before the state assignment), throwing on the uninitialized provider and
// leaving the plan stuck on isLoading forever (detail-screen spinner).

import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_blessed_bible/data/local_storage/preferences_service.dart';
import 'package:the_blessed_bible/data/models/bible_model.dart';
import 'package:the_blessed_bible/l10n/generated/app_localizations.dart';
import 'package:the_blessed_bible/models/pericope_entry.dart';
import 'package:the_blessed_bible/models/reading_plan.dart';
import 'package:the_blessed_bible/services/plan_generator.dart';
import 'package:the_blessed_bible/services/word_count_service.dart';
import 'package:the_blessed_bible/state/bible_provider.dart';
import 'package:the_blessed_bible/state/reading_plan_provider.dart';
import 'package:the_blessed_bible/theme/app_theme.dart';
import 'package:the_blessed_bible/ui/screens/custom_plan_builder_v2_screen.dart';

Map<String, dynamic> testCustomPlan() => {
      'id': 'custom-1',
      'title': 'Genesis in 2 days',
      'schedule': [
        {
          'dayNumber': 1,
          'portions': [
            {
              'book': 'Genesis',
              'startChapter': 1,
              'startVerse': 1,
              'endChapter': 1,
              'endVerse': 5,
            },
          ],
        },
        {
          'dayNumber': 2,
          'portions': [
            {
              'book': 'Genesis',
              'startChapter': 1,
              'startVerse': 6,
              'endChapter': 2,
              'endVerse': 3,
            },
          ],
        },
      ],
    };

Future<ReadingPlanState> _waitForPlan(
  ProviderContainer container,
  String planId, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  var state = container.read(readingPlanProvider(planId));
  final deadline = DateTime.now().add(timeout);
  while (state.isLoading && DateTime.now().isBefore(deadline)) {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    state = container.read(readingPlanProvider(planId));
  }
  return state;
}

void main() {
  // rootBundle (canon index for atom building) needs a binding even in
  // plain unit tests. Real async (no FakeAsync), so asset reads complete.
  TestWidgetsFlutterBinding.ensureInitialized();

  test('custom plan loads planData and clears isLoading', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        preferencesProvider.overrideWithValue(PreferencesService(prefs)),
      ],
    );
    addTearDown(container.dispose);

    container.read(preferencesProvider).saveCustomPlan(
          'custom-1',
          testCustomPlan(),
        );

    // Trigger provider creation and wait for async load to finish.
    final loaded = await _waitForPlan(container, 'custom-1');
    expect(loaded.error, isNull);
    expect(loaded.isLoading, isFalse);
    expect(loaded.planData.length, 2);
    expect(
      loaded.planData.first.passages.first.label,
      'Genesis 1:1-5',
    );
  });

  test('legacy progress backfills to atoms on load', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        preferencesProvider.overrideWithValue(PreferencesService(prefs)),
      ],
    );
    addTearDown(container.dispose);

    // Legacy prefs: day numbers only, no atoms.
    container.read(preferencesProvider).saveReadingPlanState('custom-1', {
      'planId': 'custom-1',
      'completedReadings': [1],
    });
    container.read(preferencesProvider).saveCustomPlan(
          'custom-1',
          testCustomPlan(),
        );
    final state = await _waitForPlan(container, 'custom-1');
    expect(state.error, isNull);
    expect(state.completedAtomIds, isNotEmpty);
    // Atom rule agrees with the legacy rule after backfill.
    expect(state.isDayComplete(1), isTrue);
    expect(state.isDayComplete(2), isFalse);
    expect(state.progressDisagreement, isEmpty);
  });

  test('writers maintain day numbers and atoms together', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        preferencesProvider.overrideWithValue(PreferencesService(prefs)),
      ],
    );
    addTearDown(container.dispose);

    container.read(preferencesProvider).saveCustomPlan(
          'custom-1',
          testCustomPlan(),
        );
    await _waitForPlan(container, 'custom-1');

    final notifier = container.read(readingPlanProvider('custom-1').notifier);
    notifier.markReadingComplete(2);

    var state = container.read(readingPlanProvider('custom-1'));
    expect(state.completedReadings, contains(2));
    final day2Atoms = state.dayAtoms[2]!;
    expect(day2Atoms, isNotEmpty);
    for (final a in day2Atoms) {
      expect(state.completedAtomIds, contains(a));
    }

    notifier.markReadingIncomplete(2);
    state = container.read(readingPlanProvider('custom-1'));
    expect(state.completedReadings, isNot(contains(2)));
    for (final a in day2Atoms) {
      expect(state.completedAtomIds, isNot(contains(a)));
    }
  });

  test('completion survives plan rebuilds via atoms, not labels', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        preferencesProvider.overrideWithValue(PreferencesService(prefs)),
      ],
    );
    addTearDown(container.dispose);

    container.read(preferencesProvider).saveCustomPlan(
          'custom-1',
          testCustomPlan(),
        );
    await _waitForPlan(container, 'custom-1');

    final notifier = container.read(readingPlanProvider('custom-1').notifier);
    notifier.markReadingComplete(1);
    final state = container.read(readingPlanProvider('custom-1'));
    expect(state.isDayComplete(1), isTrue);
    final recorded = Set<String>.from(state.completedAtomIds);
    expect(recorded, isNotEmpty);

    // Simulate a rebuild (repace/reload): same content atoms re-attached
    // to rebuilt plan data while the legacy day-number set is cleared.
    // Completion must follow the atoms, not the labels.
    final rebuilt = state.copyWith(
      planData: state.planData,
      dayAtoms: {1: recorded.toList(), 2: const []},
      completedReadings: {},
    );
    expect(rebuilt.isDayComplete(1), isTrue);
    expect(rebuilt.isDayComplete(2), isFalse);

    // With atoms also gone, the legacy rule applies (day 1 cleared).
    final bare = rebuilt.copyWith(completedAtomIds: {});
    expect(bare.isDayComplete(1), isFalse);
  });

  test('rest-day set rule with legacy fallback', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        preferencesProvider.overrideWithValue(PreferencesService(prefs)),
      ],
    );
    addTearDown(container.dispose);

    container.read(preferencesProvider).saveCustomPlan(
          'custom-1',
          testCustomPlan(),
        );
    await _waitForPlan(container, 'custom-1');

    final notifier = container.read(readingPlanProvider('custom-1').notifier);
    // Legacy single day still works when the set is empty.
    var state = container.read(readingPlanProvider('custom-1'));
    expect(state.isRestWeekday(1), isFalse);

    notifier.setRestDays({1, 7}); // Sun + Sat
    state = container.read(readingPlanProvider('custom-1'));
    expect(state.isRestWeekday(1), isTrue);
    expect(state.isRestWeekday(7), isTrue);
    expect(state.isRestWeekday(2), isFalse);
    expect(state.restDay, isNull);

    // Clearing the set restores no-rest behavior.
    notifier.setRestDays({});
    state = container.read(readingPlanProvider('custom-1'));
    expect(state.isRestWeekday(1), isFalse);
  });

  test('markAllPreviousRead completes every day before the given day',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        preferencesProvider.overrideWithValue(PreferencesService(prefs)),
      ],
    );
    addTearDown(container.dispose);

    container.read(preferencesProvider).saveCustomPlan(
          'custom-1',
          testCustomPlan(),
        );
    await _waitForPlan(container, 'custom-1');

    final notifier = container.read(readingPlanProvider('custom-1').notifier);
    notifier.markAllPreviousRead(2);

    final state = container.read(readingPlanProvider('custom-1'));
    expect(state.completedReadings, contains(1));
    expect(state.completedReadings, isNot(contains(2)));
  });

  test('day chapters populate from parsed refs', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        preferencesProvider.overrideWithValue(PreferencesService(prefs)),
      ],
    );
    addTearDown(container.dispose);

    final state = await _waitForPlan(container, 'chronological_1yr');
    expect(state.error, isNull);
    expect(state.planData.length, 365);
    // Day 1 reads Genesis 1-3: three chapter entries for the prompt.
    final ids = state.planData.first.chapters.map((c) => c.id).toSet();
    expect(ids.contains('Genesis_1'), isTrue);
    expect(ids.contains('Genesis_2'), isTrue);
    expect(ids.contains('Genesis_3'), isTrue);
  });

  test('markChapterComplete composes to day completion', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        preferencesProvider.overrideWithValue(PreferencesService(prefs)),
      ],
    );
    addTearDown(container.dispose);

    // Single-atom day: marking its chapter completes the day.
    container.read(preferencesProvider).saveCustomPlan(
          'custom-1',
          testCustomPlan(),
        );
    await _waitForPlan(container, 'custom-1');

    var notifier = container.read(readingPlanProvider('custom-1').notifier);
    notifier
        .markChapterComplete(PlanChapter(bookName: 'Genesis', chapterNum: 1));
    var state = container.read(readingPlanProvider('custom-1'));
    expect(state.isDayComplete(1), isTrue);
    expect(state.completedChapters, contains('Genesis_1'));

    // Partial multi-chapter day: marking one chapter stays honest —
    // atoms spanning beyond the chapter are correctly left alone.
    await _waitForPlan(container, 'chronological_1yr');
    notifier =
        container.read(readingPlanProvider('chronological_1yr').notifier);
    notifier
        .markChapterComplete(PlanChapter(bookName: 'Genesis', chapterNum: 1));
    state = container.read(readingPlanProvider('chronological_1yr'));
    expect(state.isDayComplete(1), isFalse);
    // Genesis_1 is NOT claimed: its atom (1:1-3:24) extends beyond it.
    expect(state.completedChapters, isNot(contains('Genesis_1')));
  });

  testWidgets('adjustPace loses no recorded content (atom lossless)',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        preferencesProvider.overrideWithValue(PreferencesService(prefs)),
      ],
    );
    addTearDown(container.dispose);

    // Everything touching compute/rootBundle runs under real async
    // (FakeAsync stalls isolates). File reads are sync and hermetic.
    late ReadingPlan built;
    await tester.runAsync(() async {
      final wcs = WordCountService();
      await wcs.initFromJson(
          File('assets/data/word_counts.json').readAsStringSync());
      final pericopes =
          (jsonDecode(File('assets/data/pericopes.json').readAsStringSync())
                  as List)
              .map((j) => PericopeEntry.fromJson(j as Map<String, dynamic>))
              .toList();
      final generator =
          PlanGenerator(wordCountService: wcs, allPericopes: pericopes);
      built = generator.generatePlan(
        id: 'pace-test',
        title: 'Genesis pace test',
        tracks: [
          [
            PlanRange(
                book: 'Genesis',
                startChapter: 1,
                startVerse: 1,
                endChapter: 50,
                endVerse: 26),
          ],
        ],
        days: 30,
        cadence: 7,
      );
    });
    container.read(preferencesProvider).saveCustomPlan(
          'pace-test',
          built.toJson(),
        );

    // Load and complete 2 days.
    await tester.runAsync(() async {
      container.read(readingPlanProvider('pace-test'));
      for (var i = 0; i < 100; i++) {
        final s = container.read(readingPlanProvider('pace-test'));
        if (!s.isLoading) break;
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    });
    var state = container.read(readingPlanProvider('pace-test'));
    expect(state.error, isNull);
    expect(state.planData.length, 30);
    container
        .read(readingPlanProvider('pace-test').notifier)
        .markReadingComplete(1);
    container
        .read(readingPlanProvider('pace-test').notifier)
        .markReadingComplete(2);
    state = container.read(readingPlanProvider('pace-test'));
    final before = Set<String>.from(state.completedAtomIds);
    expect(before, isNotEmpty);

    // Repace 30 -> 15 days.
    String? err;
    await tester.runAsync(() async {
      err = await container
          .read(readingPlanProvider('pace-test').notifier)
          .adjustPace(15);
      for (var i = 0; i < 100; i++) {
        final s = container.read(readingPlanProvider('pace-test'));
        if (!s.isLoading) break;
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    });
    expect(err, isNull);
    state = container.read(readingPlanProvider('pace-test'));
    expect(state.error, isNull);
    expect(state.planData.length, 15);
    // Lossless: every previously recorded atom is still recorded.
    expect(state.completedAtomIds, containsAll(before));
  });

  testWidgets(
      'CustomPlanBuilderV2Screen applies scope presets, 5-day rest, and localized preview',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = PreferencesService(await SharedPreferences.getInstance());
    final wcs = WordCountService();
    await tester.runAsync(() async {
      await wcs.initFromJson(
          File('assets/data/word_counts.json').readAsStringSync());
    });
    final books = [
      BibleBook(
        name: 'Genesis',
        abbreviation: 'GEN',
        chapters: [
          BibleChapter(number: 1, verses: [BibleVerse(number: 1, text: 'a')]),
        ],
      ),
      BibleBook(
        name: 'Matthew',
        abbreviation: 'MAT',
        chapters: [
          BibleChapter(number: 1, verses: [BibleVerse(number: 1, text: 'b')]),
        ],
      ),
      BibleBook(
        name: 'John',
        abbreviation: 'JHN',
        chapters: [
          BibleChapter(number: 1, verses: [BibleVerse(number: 1, text: 'c')]),
        ],
      ),
    ];

    final container = ProviderContainer(
      overrides: [
        preferencesProvider.overrideWithValue(prefs),
        wordCountServiceProvider.overrideWithValue(wcs),
        bibleProvider.overrideWith(() => _StubBooksNotifier(books)),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.lightTheme(1.0),
          home: const CustomPlanBuilderV2Screen(),
        ),
      ),
    );
    await tester.runAsync(() async {
      for (var i = 0; i < 60; i++) {
        if (find.text('Évangiles').evaluate().isNotEmpty) break;
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    await tester.pump();

    // Apply Gospels quick scope preset (in French: Évangiles).
    await tester.tap(find.widgetWithText(ActionChip, 'Évangiles'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    expect(find.textContaining('Matthieu'), findsWidgets);

    // Select 5-day/week rest days (Sat & Sun) and save.
    final fiveDayChip = find.text('Sam & Dim (5/sem)');
    await tester.ensureVisible(fiveDayChip);
    await tester.pump();
    await tester.tap(fiveDayChip);
    await tester.pump();

    final saveBtn = find.widgetWithText(FilledButton, 'Créer et enregistrer →');
    await tester.ensureVisible(saveBtn);
    await tester.pump();
    await tester.tap(saveBtn);
    await tester.pump(const Duration(milliseconds: 200));

    final customIds = prefs.getCustomPlanIds();
    expect(customIds, hasLength(1));
    final savedState = prefs.getReadingPlanState(customIds.first);
    expect(savedState?['restDays'], unorderedEquals([1, 7]));
  });
}

class _StubBooksNotifier extends BibleNotifier {
  _StubBooksNotifier(this._books);
  final List<BibleBook> _books;
  @override
  BibleState build() => BibleState(isLoading: false, books: _books);
}
