import '../data/bible_books.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/bible_model.dart';
import '../utils/isolate_parsers.dart';
import '../services/bible_database_service.dart';

class BibleState {
  final bool isLoading;
  final List<BibleBook> books;
  final String error;

  BibleState({
    this.isLoading = false,
    this.books = const [],
    this.error = '',
  });

  BibleState copyWith({
    bool? isLoading,
    List<BibleBook>? books,
    String? error,
  }) {
    return BibleState(
      isLoading: isLoading ?? this.isLoading,
      books: books ?? this.books,
      error: error ?? this.error,
    );
  }
}

class BibleNotifier extends Notifier<BibleState> {
  @override
  BibleState build() {
    _loadBible();
    return BibleState(isLoading: true);
  }

  Future<void> _loadBible() async {
    try {
      // KJV backbone loads from the offline database (never JSON, never
      // network). The query below also drives DB install/verify/repair, so
      // the splash screen stays active until content is fully ready.
      //
      // Read in 6 multi-book batches (11 books per batch) instead of 66
      // individual round-trips across the platform channel, cutting IPC
      // overhead by 11x while keeping each batch small enough for smooth
      // frame budgets.
      final booksList = <BibleBook>[];
      const batchSize = 11;
      for (var start = 1; start <= kBibleBookNames.length; start += batchSize) {
        final end = (start + batchSize - 1 > kBibleBookNames.length)
            ? kBibleBookNames.length
            : start + batchSize - 1;
        final rows =
            await bibleDbService.getBooksVersesRange('kjv', start, end);
        booksList.addAll(parseBibleRows(rows));
      }

      state = state.copyWith(isLoading: false, books: booksList);
    } catch (e) {
      state =
          state.copyWith(isLoading: false, error: 'Failed to load Bible: $e');
    }
  }
}

final bibleProvider =
    NotifierProvider<BibleNotifier, BibleState>(BibleNotifier.new);

class FlatChapter {
  final BibleBook book;
  final int bookNumber;
  final BibleChapter chapter;
  FlatChapter(this.book, this.bookNumber, this.chapter);
}

final flatChaptersProvider = Provider<List<FlatChapter>>((ref) {
  final bibleState = ref.watch(bibleProvider);
  if (bibleState.isLoading || bibleState.books.isEmpty) return [];

  final List<FlatChapter> chapters = [];
  for (int i = 0; i < bibleState.books.length; i++) {
    final book = bibleState.books[i];
    final bookNum = i + 1;
    for (final chapter in book.chapters) {
      chapters.add(FlatChapter(book, bookNum, chapter));
    }
  }
  return chapters;
});

typedef ChapterKey = ({
  String translationId,
  int bookNumber,
  int chapterNumber
});

final translationChapterProvider = FutureProvider.autoDispose
    .family<List<BibleVerse>, ChapterKey>((ref, key) async {
  return bibleDbService.getChapter(
      key.translationId, key.bookNumber, key.chapterNumber);
});

typedef StrongsChapterKey = ({int bookNumber, int chapterNumber});

/// Strong's-tagged KJV verses for the current chapter, loaded only while
/// the Strong's option is on. Empty when the table is unavailable.
final strongsChapterProvider = FutureProvider.autoDispose
    .family<Map<int, String>, StrongsChapterKey>((ref, key) async {
  try {
    return await bibleDbService.getKjvStrongsChapter(
        key.bookNumber, key.chapterNumber);
  } catch (_) {
    return const <int, String>{};
  }
});
