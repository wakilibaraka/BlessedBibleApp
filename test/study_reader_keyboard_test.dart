// Plan Reader (StudyReaderScreen): multi-chapter passage resolution, active
// translation subtitle, Listen button, and desktop keyboard shortcuts with
// EditableText / modal-route guards.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_blessed_bible/data/local_storage/preferences_service.dart';
import 'package:the_blessed_bible/data/models/bible_model.dart';
import 'package:the_blessed_bible/models/commentary_entry.dart';
import 'package:the_blessed_bible/models/pericope_entry.dart';
import 'package:the_blessed_bible/models/plan_spec.dart';
import 'package:the_blessed_bible/state/bible_provider.dart';
import 'package:the_blessed_bible/state/commentary_provider.dart';
import 'package:the_blessed_bible/state/pericopes_provider.dart';
import 'package:the_blessed_bible/state/reading_plan_provider.dart';
import 'package:the_blessed_bible/state/translation_provider.dart';
import 'package:the_blessed_bible/theme/app_theme.dart';
import 'package:the_blessed_bible/ui/screens/study_reader_screen.dart';

class _StubBibleNotifier extends BibleNotifier {
  _StubBibleNotifier(this._books);
  final List<BibleBook> _books;
  @override
  BibleState build() => BibleState(isLoading: false, books: _books);
}

class _StubTranslationNotifier extends TranslationNotifier {
  _StubTranslationNotifier(this._id);
  final String _id;
  @override
  String build() => _id;
}

class _StubPericopesNotifier extends PericopesNotifier {
  @override
  Map<String, List<PericopeEntry>> build() => const {};
  @override
  List<PericopeEntry> getPericopesForChapter(
    String book,
    int chapter, {
    String? translationId,
  }) =>
      const [];
}

class _StubCommentaryNotifier extends CommentaryNotifier {
  @override
  Future<List<CommentaryEntry>> build() async => const [];
  @override
  Set<String> get versesWithCommentarySet => const {};
}

class _TestPlanNotifier extends ReadingPlanNotifier {
  _TestPlanNotifier(super.planId, this._initial);
  final ReadingPlanState _initial;

  @override
  ReadingPlanState build() => _initial;

  @override
  void markReadingComplete(int day) {
    state = state.copyWith(
      completedReadings: {...state.completedReadings, day},
      completedAtomIds: {
        ...state.completedAtomIds,
        ...?state.dayAtoms[day],
      },
    );
  }
}

List<BibleBook> _testBooks() => [
      BibleBook(
        name: 'Genesis',
        abbreviation: 'GEN',
        chapters: [
          BibleChapter(number: 1, verses: [
            BibleVerse(number: 1, text: 'In the beginning'),
            BibleVerse(number: 2, text: 'And the earth was without form'),
          ]),
          BibleChapter(number: 2, verses: [
            BibleVerse(number: 1, text: 'Thus the heavens were finished'),
          ]),
        ],
      ),
    ];

ReadingPlanState _twoChapterPlanState() => ReadingPlanState(
      isLoading: false,
      planId: 'custom_reader_test',
      planStartedOn: DateTime.now(),
      dayAtoms: const {
        1: ['Genesis|1|1|2|1'],
      },
      planData: [
        PlanDayData(
          day: 1,
          week: 1,
          title: 'Day 1',
          passages: [
            PlanPassage(
              label: 'Genesis 1–2',
              refs: const ['Genesis 1-2'],
              parsedRefs: const [
                PlanRefSpec(
                  book: 'Genesis',
                  startChapter: 1,
                  startVerse: 1,
                  endChapter: 2,
                  endVerse: 1,
                  label: 'Genesis 1–2',
                ),
              ],
            ),
          ],
        ),
      ],
    );

void main() {
  Future<ProviderContainer> pumpReader(
    WidgetTester tester, {
    String translation = 'web',
    bool withEditableSibling = false,
    FocusNode? editableFocus,
  }) async {
    SharedPreferences.setMockInitialValues({
      'custom_plan_custom_reader_test':
          '{"id":"custom_reader_test","title":"Genesis Read"}',
    });
    final prefs = PreferencesService(await SharedPreferences.getInstance());
    final container = ProviderContainer(
      overrides: [
        preferencesProvider.overrideWithValue(prefs),
        bibleProvider.overrideWith(() => _StubBibleNotifier(_testBooks())),
        activeTranslationProvider
            .overrideWith(() => _StubTranslationNotifier(translation)),
        pericopesProvider.overrideWith(_StubPericopesNotifier.new),
        commentaryProvider.overrideWith(_StubCommentaryNotifier.new),
        readingPlanProvider('custom_reader_test')
            .overrideWith(() => _TestPlanNotifier(
                  'custom_reader_test',
                  _twoChapterPlanState(),
                )),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.lightTheme(1.0),
          home: Scaffold(
            body: Column(
              children: [
                if (withEditableSibling) TextField(focusNode: editableFocus),
                Expanded(
                  child: StudyReaderScreen(
                    payload: const StudySessionPayload.plan(
                      planId: 'custom_reader_test',
                      dayNum: 1,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    return container;
  }

  testWidgets(
      'shows active translation subtitle, Listen button, and expands multi-chapter ref',
      (tester) async {
    await pumpReader(tester, translation: 'web');

    expect(find.textContaining('WEB · Day 1'), findsOneWidget);
    expect(find.text('Genesis 1'), findsOneWidget);
    expect(find.byIcon(Icons.headphones_rounded), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(find.text('Genesis 2'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(find.text('Genesis 1'), findsOneWidget);
  });

  testWidgets('Escape clears selection before popping, Cmd+Enter completes day',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = PreferencesService(await SharedPreferences.getInstance());
    final container = ProviderContainer(
      overrides: [
        preferencesProvider.overrideWithValue(prefs),
        bibleProvider.overrideWith(() => _StubBibleNotifier(_testBooks())),
        activeTranslationProvider
            .overrideWith(() => _StubTranslationNotifier('kjv')),
        pericopesProvider.overrideWith(_StubPericopesNotifier.new),
        commentaryProvider.overrideWith(_StubCommentaryNotifier.new),
        readingPlanProvider('custom_reader_test')
            .overrideWith(() => _TestPlanNotifier(
                  'custom_reader_test',
                  _twoChapterPlanState(),
                )),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.lightTheme(1.0),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const StudyReaderScreen(
                          payload: StudySessionPayload.plan(
                            planId: 'custom_reader_test',
                            dayNum: 1,
                          ),
                        ),
                      ),
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Select verse 1 (pump past double-tap disambiguation window).
    await tester
        .tap(find.textContaining('In the beginning', findRichText: true));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byIcon(Icons.highlight_rounded), findsOneWidget);

    // First Escape clears selection without popping reader.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byIcon(Icons.highlight_rounded), findsNothing);
    expect(find.text('Genesis 1'), findsOneWidget);

    // Advance to final passage and complete with Cmd+Enter.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(find.text('Genesis 2'), findsOneWidget);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(
      container
          .read(readingPlanProvider('custom_reader_test'))
          .isDayComplete(1),
      isTrue,
    );
    expect(find.text('Open'), findsOneWidget);
  });

  testWidgets(
      'keyboard shortcuts do not hijack input when EditableText focused',
      (tester) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await pumpReader(
      tester,
      withEditableSibling: true,
      editableFocus: focusNode,
    );

    focusNode.requestFocus();
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(find.text('Genesis 1'), findsOneWidget);
    expect(find.text('Genesis 2'), findsNothing);
  });
}
