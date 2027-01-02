import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/commentary_entry.dart';
import '../models/study_content_category.dart';
import '../data/local_storage/preferences_service.dart';
import 'package:flutter/foundation.dart';
import '../utils/isolate_parsers.dart';
import '../utils/log.dart';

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

  /// Devotionals stay in the Study tab and never appear as commentary.
  static bool _isCommentary(CommentaryEntry e) =>
      e.category != StudyContentCategory.devotional;

  List<CommentaryEntry> commentaryForVerse(
      String book, int chapter, int verse) {
    final list = state.value ?? [];
    return list
        .where((e) =>
            _isCommentary(e) &&
            e.scope.type == 'verse' &&
            e.scope.book?.toLowerCase() == book.toLowerCase() &&
            e.scope.chapter == chapter &&
            e.scope.verse == verse)
        .toList();
  }

  List<CommentaryEntry> commentaryForChapterVerses(String book, int chapter) {
    final list = state.value ?? [];
    final entries = list
        .where((e) =>
            _isCommentary(e) &&
            e.scope.type == 'verse' &&
            e.scope.book?.toLowerCase() == book.toLowerCase() &&
            e.scope.chapter == chapter)
        .toList();
    entries.sort((a, b) => (a.scope.verse ?? 0).compareTo(b.scope.verse ?? 0));
    return entries;
  }

  List<CommentaryEntry> commentaryForChapter(String book, int chapter) {
    final list = state.value ?? [];
    return list
        .where((e) =>
            _isCommentary(e) &&
            e.scope.type == 'chapter' &&
            e.scope.book?.toLowerCase() == book.toLowerCase() &&
            e.scope.chapter == chapter)
        .toList();
  }

  List<CommentaryEntry> commentaryForBook(String book) {
    final list = state.value ?? [];
    return list
        .where((e) =>
            _isCommentary(e) &&
            e.scope.type == 'book' &&
            e.scope.book?.toLowerCase() == book.toLowerCase())
        .toList();
  }

  List<CommentaryEntry> commentaryForTopic(String topic) {
    final list = state.value ?? [];
    return list
        .where((e) =>
            _isCommentary(e) &&
            e.scope.type == 'topic' &&
            e.scope.topic?.toLowerCase() == topic.toLowerCase())
        .toList();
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
