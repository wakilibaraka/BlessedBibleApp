import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/commentary_entry.dart';
import '../models/study_content_category.dart';
import '../data/local_storage/preferences_service.dart';
import 'package:flutter/foundation.dart';
import '../utils/isolate_parsers.dart';
import '../utils/log.dart';
import '../utils/word_study.dart';

final loadJfbProvider = NotifierProvider<JfbRequested, bool>(JfbRequested.new);

final bundledCommentaryProvider =
    FutureProvider<List<CommentaryEntry>>((ref) async {
  final text = await rootBundle.loadString('assets/commentary/commentary.json');
  return compute(parseCommentaryJson, text);
});

final jfbCommentaryProvider =
    FutureProvider<List<CommentaryEntry>>((ref) async {
  final data = await rootBundle.load('assets/commentary/jfb.json.gz');
  return compute(parseGzipCommentaryJson,
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
});

class JfbRequested extends Notifier<bool> {
  @override
  bool build() => false;

  void open() => state = true;
}

final jfbMarkersProvider = FutureProvider<Set<String>>((ref) async {
  final index = await rootBundle.loadString('assets/commentary/jfb_index.txt');
  return index.trim().split('\n').toSet();
});

class CommentaryNotifier extends AsyncNotifier<List<CommentaryEntry>> {
  List<String> _cachedFormattedVerses = [];
  Set<String> _cachedVersesWithCommentary = {};
  Set<String> _cachedVersesWithDevotionals = {};
  Set<String> _cachedVersesWithNotes = {};
  Set<String> _cachedChapters = {};
  Set<String> _cachedBooksLower = {};
  Set<String> _cachedChaptersLower = {};
  Set<String> _cachedVerseKeysLower = {};
  List<CommentaryEntry>? _indexedSource;
  final Map<String, List<CommentaryEntry>> _verseIndex = {};
  final Map<String, List<CommentaryEntry>> _chapterVerseIndex = {};
  final Map<String, List<CommentaryEntry>> _chapterAllIndex = {};
  final Map<String, List<CommentaryEntry>> _chapterIndex = {};
  final Map<String, List<CommentaryEntry>> _bookIndex = {};
  final Map<String, List<CommentaryEntry>> _topicIndex = {};
  final Map<String, Set<int>> _proseVersesByChapter = {};
  final Map<String, Set<int>> _wordStudyVersesByChapter = {};

  /// Builds lookup maps once per loaded entry list. Filtering all ~25k entries
  /// for every sheet build and scroll tick caused jank on long chapters.
  void _ensureIndex() {
    final list = state.value ?? const <CommentaryEntry>[];
    if (identical(list, _indexedSource)) return;
    _indexedSource = list;
    _verseIndex.clear();
    _chapterVerseIndex.clear();
    _chapterAllIndex.clear();
    _chapterIndex.clear();
    _bookIndex.clear();
    _topicIndex.clear();
    _proseVersesByChapter.clear();
    _wordStudyVersesByChapter.clear();

    for (final e in list) {
      if (e.category == StudyContentCategory.devotional) continue;
      final scope = e.scope;
      if (scope.type == 'topic') {
        final topic = scope.topic?.toLowerCase();
        if (topic != null) _topicIndex.putIfAbsent(topic, () => []).add(e);
        continue;
      }
      final book = scope.book?.toLowerCase();
      if (book == null) continue;
      final chapter = scope.chapter;
      if (scope.type == 'verse' && chapter != null && scope.verse != null) {
        _verseIndex
            .putIfAbsent('$book|$chapter|${scope.verse}', () => [])
            .add(e);
        _chapterVerseIndex.putIfAbsent('$book|$chapter', () => []).add(e);
        _chapterAllIndex.putIfAbsent('$book|$chapter', () => []).add(e);
      } else if (scope.type == 'chapter' && chapter != null) {
        _chapterIndex.putIfAbsent('$book|$chapter', () => []).add(e);
        _chapterAllIndex.putIfAbsent('$book|$chapter', () => []).add(e);
      } else if (scope.type == 'book') {
        _bookIndex.putIfAbsent(book, () => []).add(e);
      }
    }
    for (final entries in _chapterVerseIndex.values) {
      entries
          .sort((a, b) => (a.scope.verse ?? 0).compareTo(b.scope.verse ?? 0));
    }
  }

  /// Verses in [chapter] that have prose commentary, not only definitions.
  Set<int> versesWithProseCommentaryInChapter(String book, int chapter) {
    _classifyChapter(book, chapter);
    return _proseVersesByChapter['${book.toLowerCase()}|$chapter'] ??
        const <int>{};
  }

  /// Verses in [chapter] that have only word-study definitions.
  Set<int> versesWithWordStudyInChapter(String book, int chapter) {
    _classifyChapter(book, chapter);
    return _wordStudyVersesByChapter['${book.toLowerCase()}|$chapter'] ??
        const <int>{};
  }

  void _classifyChapter(String book, int chapter) {
    _ensureIndex();
    final key = '${book.toLowerCase()}|$chapter';
    if (_proseVersesByChapter.containsKey(key)) return;
    final prose = <int>{};
    final words = <int>{};
    for (final e in _chapterVerseIndex[key] ?? const <CommentaryEntry>[]) {
      final verse = e.scope.verse;
      if (verse == null) continue;
      if (entryHasCommentaryProse(e)) {
        prose.add(verse);
      } else if (entryHasWordStudy(e)) {
        words.add(verse);
      }
    }
    _proseVersesByChapter[key] = Set.unmodifiable(prose);
    _wordStudyVersesByChapter[key] = Set.unmodifiable(words);
  }

  @override
  Future<List<CommentaryEntry>> build() async {
    final bundled = ref.watch(bundledCommentaryProvider.future);
    final jfb = ref.watch(loadJfbProvider)
        ? ref.watch(jfbCommentaryProvider.future)
        : Future.value(const <CommentaryEntry>[]);
    try {
      final packs = await Future.wait([bundled, jfb]);
      final entries = packs.expand((pack) => pack).toList();

      final verses = <String>{};
      final vCommSet = <String>{};
      final vDevoSet = <String>{};
      final vNoteSet = <String>{};
      final cSet = <String>{};
      final bLower = <String>{};
      final cLower = <String>{};
      final vLower = <String>{};

      for (final e in entries) {
        final b = e.scope.book;
        final c = e.scope.chapter;
        final v = e.scope.verse;

        if (b != null) {
          final bl = b.toLowerCase();
          if (e.scope.type == 'book') {
            bLower.add(bl);
          } else if (c != null) {
            if (e.scope.type == 'chapter') {
              cSet.add('$b|$c');
              cLower.add('$bl|$c');
            } else if (e.scope.type == 'verse') {
              vLower.add('$bl|$c|$v');
              if (v != null) {
                final key = '$b|$c|$v';
                if (e.category == StudyContentCategory.devotional) {
                  vDevoSet.add(key);
                } else if (e.category == StudyContentCategory.studyNote) {
                  vNoteSet.add(key);
                } else {
                  vCommSet.add(key);
                }
                verses.add('$b $c:$v');
              }
            }
          }
        }
      }

      _cachedChapters = cSet;
      _cachedBooksLower = bLower;
      _cachedChaptersLower = cLower;
      _cachedVerseKeysLower = vLower;
      _cachedVersesWithCommentary = vCommSet;
      _cachedVersesWithDevotionals = vDevoSet;
      _cachedVersesWithNotes = vNoteSet;
      _cachedFormattedVerses = verses.toList()..sort();

      return entries;
    } catch (e) {
      // Never fail silently: providers surface the error so screens render
      // an honest error + retry instead of a permanently blank library.
      logDebug('commentaryProvider failed to load bundled commentary: $e');
      throw StateError('Could not load commentary ($e).');
    }
  }

  /// Verses with a commentary study, as `book|chapter|verse`.
  ///
  /// The load fills this cache; deriving it from the entries when it is empty
  /// keeps readers correct when the entries arrive some other way (tests, a
  /// provider override) instead of silently losing every marker.
  Set<String> get versesWithCommentarySet {
    if (_cachedVersesWithCommentary.isNotEmpty) {
      return _cachedVersesWithCommentary;
    }
    final entries = state.value;
    if (entries == null || entries.isEmpty) return _cachedVersesWithCommentary;
    final set = <String>{};
    for (final e in entries) {
      if (e.scope.type != 'verse' || e.scope.verse == null) continue;
      if (e.category != StudyContentCategory.commentary) continue;
      set.add('${e.scope.book}|${e.scope.chapter}|${e.scope.verse}');
    }
    return _cachedVersesWithCommentary = set;
  }

  Set<String> get versesWithDevotionalsSet => _cachedVersesWithDevotionals;
  Set<String> get versesWithNotesSet => _cachedVersesWithNotes;
  Set<String> get chaptersWithCommentarySet => _cachedChapters;

  List<CommentaryEntry> commentaryForVerse(
      String book, int chapter, int verse) {
    _ensureIndex();
    return _verseIndex['${book.toLowerCase()}|$chapter|$verse'] ??
        const <CommentaryEntry>[];
  }

  List<CommentaryEntry> commentaryForChapterVerses(String book, int chapter) {
    _ensureIndex();
    return _chapterVerseIndex['${book.toLowerCase()}|$chapter'] ??
        const <CommentaryEntry>[];
  }

  List<CommentaryEntry> commentaryForChapter(String book, int chapter) {
    _ensureIndex();
    return _chapterIndex['${book.toLowerCase()}|$chapter'] ??
        const <CommentaryEntry>[];
  }

  /// Chapter and verse studies for a chapter together, in source order.
  List<CommentaryEntry> commentaryForChapterAll(String book, int chapter) {
    _ensureIndex();
    return _chapterAllIndex['${book.toLowerCase()}|$chapter'] ??
        const <CommentaryEntry>[];
  }

  List<CommentaryEntry> commentaryForBook(String book) {
    _ensureIndex();
    return _bookIndex[book.toLowerCase()] ?? const <CommentaryEntry>[];
  }

  List<CommentaryEntry> commentaryForTopic(String topic) {
    _ensureIndex();
    return _topicIndex[topic.toLowerCase()] ?? const <CommentaryEntry>[];
  }

  bool hasCommentary(String book, int chapter, int? verse) {
    final bl = book.toLowerCase();
    return _cachedVerseKeysLower.contains('$bl|$chapter|$verse') ||
        _cachedChaptersLower.contains('$bl|$chapter') ||
        _cachedBooksLower.contains(bl);
  }

  List<String> get versesWithCommentary => _cachedFormattedVerses;
}

final commentaryProvider =
    AsyncNotifierProvider<CommentaryNotifier, List<CommentaryEntry>>(
  CommentaryNotifier.new,
);

class CommentaryBookmarksNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final prefs = ref.watch(preferencesProvider);
    return prefs.getCommentaryBookmarks().toSet();
  }

  void toggleBookmark(String book, int chapter, int? verse) {
    final key = '$book|$chapter|${verse ?? "all"}';
    final current = Set<String>.from(state);
    if (current.contains(key)) {
      current.remove(key);
    } else {
      current.add(key);
    }
    state = current;
    ref.read(preferencesProvider).saveCommentaryBookmarks(current.toList());
  }

  bool isBookmarked(String book, int chapter, int? verse) {
    final key = '$book|$chapter|${verse ?? "all"}';
    return state.contains(key);
  }
}

final commentaryBookmarksProvider =
    NotifierProvider<CommentaryBookmarksNotifier, Set<String>>(
  CommentaryBookmarksNotifier.new,
);

/// Returns true if ANY commentary entry exists for [book]/[chapter].
/// Widgets can call: ref.watch(commentaryForChapterProvider(('Hebrews', 12)))
final commentaryForChapterProvider =
    Provider.family<bool, (String, int)>((ref, args) {
  final (book, chapter) = args;
  // Watch the async commentary state so consumers rebuild once loaded.
  ref.watch(commentaryProvider);
  final notifier = ref.read(commentaryProvider.notifier);
  return notifier.hasCommentary(book, chapter, null) ||
      (ref.watch(jfbMarkersProvider).value?.contains('$book|$chapter') ??
          false);
});
