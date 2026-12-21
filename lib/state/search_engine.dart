import 'dart:async';
import 'dart:isolate';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/bible_model.dart';
import '../models/commentary_entry.dart';
import '../models/pericope_entry.dart';
import '../data/models/home_data.dart';
import 'bible_provider.dart';
import 'notes_provider.dart';
import 'commentary_provider.dart';
import 'translation_provider.dart';
import 'pericopes_provider.dart';
import '../services/bible_database_service.dart';
import '../l10n/l10n.dart';

enum SearchResultType {
  reference,
  bible,
  commentary,
  history,
  note,
  pericope,
  dictionary
}

class SearchResult {
  final String title;
  final String subtitle;
  final String snippet;
  final SearchResultType type;
  final Map<String, dynamic> metadata;

  SearchResult({
    required this.title,
    required this.subtitle,
    required this.snippet,
    required this.type,
    this.metadata = const {},
  });

  Map<String, dynamic> toJson() => {
        'title': title,
        'subtitle': subtitle,
        'snippet': snippet,
        'type': type.name,
        'metadata': metadata,
      };

  factory SearchResult.fromJson(Map<String, dynamic> json) => SearchResult(
        title: json['title'] as String,
        subtitle: json['subtitle'] as String,
        snippet: json['snippet'] as String,
        type: SearchResultType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => SearchResultType.bible,
        ),
        metadata: (json['metadata'] as Map<String, dynamic>?) ?? {},
      );
}

/// The result's subtitle in the interface language. Results are built
/// (often in an isolate) and saved with English labels; this translates
/// them for display from the result's type and metadata, falling back to
/// the stored text when the metadata isn't there (older saved results).
String searchResultSubtitle(SearchResult r, AppLocalizations l10n) {
  final m = r.metadata;
  switch (r.type) {
    case SearchResultType.bible:
      return r.subtitle == 'Bible Verse'
          ? l10n.miscSearchBibleVerse
          : r.subtitle;
    case SearchResultType.commentary:
      final author = m['author'];
      if (author is! String) return r.subtitle;
      return author.isEmpty
          ? l10n.miscSearchCommentary
          : l10n.miscSearchCommentaryBy(author);
    case SearchResultType.note:
      final date = m['date'];
      return date is String ? l10n.miscSearchNote(date) : r.subtitle;
    case SearchResultType.reference:
      return m['jumpTo'] == true ? l10n.miscSearchJumpTo : r.subtitle;
    case SearchResultType.dictionary:
      final sources = m['sources'];
      return sources is String
          ? l10n.miscSearchDictionary(sources)
          : r.subtitle;
    default:
      return r.subtitle;
  }
}

/// The result's snippet in the interface language (only the generated
/// "Go to …" and most-read snippets are UI text; the rest is content).
String searchResultSnippet(SearchResult r, AppLocalizations l10n) {
  final m = r.metadata;
  final visits = m['visits'];
  if (visits is int) return l10n.miscMostReadSnippet(visits);
  if (r.type == SearchResultType.reference && m['jumpTo'] == true) {
    final book = m['bookName'] as String? ?? r.title;
    final chapter = m['chapter'] as int? ?? 1;
    final verse = m['verse'];
    return verse is int
        ? l10n.miscSearchGoToVerse(book, chapter, verse)
        : l10n.miscSearchGoToChapter(book, chapter);
  }
  return r.snippet;
}

class SearchItem {
  final int id;
  final SearchResultType type;
  final String title;
  final String subtitle;
  final String text;
  final Map<String, dynamic> metadata;

  SearchItem({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.text,
    required this.metadata,
  });
}

class IndexData {
  final List<SearchItem> corpus;
  final Map<String, List<int>> invertedIndex;
  final List<String> sortedKeys;

  IndexData(this.corpus, this.invertedIndex, [List<String>? sortedKeys])
      : sortedKeys = sortedKeys ?? invertedIndex.keys.toList()
          ..sort();
}

class IndexBuildArgs {
  final List<BibleBook>? bibleBooks;
  final List<Map<String, dynamic>>? dbVerses;
  final List<CommentaryEntry>? commentaryData;
  final List<PericopeEntry>? pericopes;
  final List<PersonalNote> notes;

  IndexBuildArgs(this.bibleBooks, this.dbVerses, this.commentaryData,
      this.pericopes, this.notes);
}

class SearchQueryArgs {
  final String query;
  final IndexData indexData;
  final List<BibleBook>? bibleBooks;
  final List<CommentaryEntry>? commentaryData;
  final List<PersonalNote> notes;
  final bool includeOt;
  final bool includeNt;
  final bool includeCommentary;
  final bool includeNotes;
  final bool exactMatch;
  final String? filterBook;

  /// Typo tolerance (edit distance <= 2 fallback). Off by default.
  final bool fuzzyMatch;

  SearchQueryArgs(
    this.query,
    this.indexData,
    this.bibleBooks,
    this.commentaryData,
    this.notes,
    this.includeOt,
    this.includeNt,
    this.includeCommentary,
    this.includeNotes,
    this.exactMatch,
    this.filterBook, [
    this.fuzzyMatch = false,
  ]);
}

/// Levenshtein edit distance (two-row DP). Used by the fuzzy fallback.
int _levenshtein(String a, String b) {
  if (a == b) return 0;
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;
  var prev = List<int>.generate(b.length + 1, (i) => i);
  var curr = List<int>.filled(b.length + 1, 0);
  for (var i = 1; i <= a.length; i++) {
    curr[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
      var v = prev[j] + 1;
      final ins = curr[j - 1] + 1;
      if (ins < v) v = ins;
      final sub = prev[j - 1] + cost;
      if (sub < v) v = sub;
      curr[j] = v;
    }
    final tmp = prev;
    prev = curr;
    curr = tmp;
  }
  return prev[b.length];
}

List<String> _tokenize(String text) {
  // Lowercase and replace non-alphanumeric (except spaces) with spaces, then split
  return text
      .toLowerCase()
      .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ')
      .split(RegExp(r'\s+'))
      .where((t) => t.isNotEmpty)
      .toList();
}

IndexData buildIndexIsolate(IndexBuildArgs args) {
  final corpus = <SearchItem>[];
  final index = <String, List<int>>{};
  int nextId = 0;

  void addTokens(int id, String text) {
    final tokens = _tokenize(text);
    // Use a set to avoid duplicate document IDs for the same token
    for (final token in tokens.toSet()) {
      index.putIfAbsent(token, () => []).add(id);
    }
  }

  // 1. Bible Books
  if (args.dbVerses != null && args.bibleBooks != null) {
    for (final v in args.dbVerses!) {
      final bookNum = v['book_number'] as int;
      final ch = v['chapter'] as int;
      final ver = v['verse'] as int;
      final text = v['text'] as String;
      final isOt = bookNum <= 39;
      // bibleBooks is 0-indexed, bookNum is 1-indexed
      final book = args.bibleBooks![bookNum - 1];

      final item = SearchItem(
        id: nextId++,
        type: SearchResultType.bible,
        title: '${book.name} $ch:$ver',
        subtitle: 'Bible Verse',
        text: text,
        metadata: {
          'book': book.name,
          'bookAbbrev': book.abbreviation,
          'chapter': ch,
          'verse': ver,
          'text': text,
          'isOt': isOt,
        },
      );
      corpus.add(item);
      addTokens(item.id, '${item.title} ${item.text}');
    }
  } else if (args.bibleBooks != null) {
    for (int i = 0; i < args.bibleBooks!.length; i++) {
      final book = args.bibleBooks![i];
      final isOt = i < 39;
      for (final chapter in book.chapters) {
        for (final verse in chapter.verses) {
          final item = SearchItem(
            id: nextId++,
            type: SearchResultType.bible,
            title: '${book.name} ${chapter.number}:${verse.number}',
            subtitle: 'Bible Verse',
            text: verse.text,
            metadata: {
              'book': book.name,
              'bookAbbrev': book.abbreviation,
              'chapter': chapter.number,
              'verse': verse.number,
              'text': verse.text,
              'isOt': isOt,
            },
          );
          corpus.add(item);
          addTokens(item.id, '${item.title} ${item.text}');
        }
      }
    }
  }

  // 2. Commentary
  if (args.commentaryData != null) {
    for (final entry in args.commentaryData!) {
      final scope = entry.scope;
      final bookName = scope.book ?? 'Commentary';
      final chapterNum = scope.chapter;
      final verseNum = scope.verse;

      final String authorLabel =
          entry.author.isNotEmpty ? '${entry.author} Commentary' : 'Commentary';
      String locTitle =
          scope.topic ?? scope.custom ?? scope.book ?? entry.source;
      if (chapterNum != null) locTitle += ' $chapterNum';
      if (verseNum != null) locTitle += ':$verseNum';

      final item = SearchItem(
        id: nextId++,
        type: SearchResultType.commentary,
        title: locTitle,
        subtitle: authorLabel,
        text:
            (entry.author.isNotEmpty ? '«${entry.author}» ' : '') + entry.text,
        metadata: {
          'bookName': bookName,
          'author': entry.author,
          'entryId': entry.id,
          'source': entry.source,
          if (chapterNum != null) 'chapter': chapterNum,
          if (verseNum != null) 'verse': verseNum,
        },
      );
      corpus.add(item);
      addTokens(item.id, '${entry.source} ${item.title} ${item.text}');
    }
  }

  // Notes are now indexed separately during search to avoid full re-index

  // 3. Pericopes
  if (args.pericopes != null) {
    for (final pericope in args.pericopes!) {
      final item = SearchItem(
        id: nextId++,
        type: SearchResultType.pericope,
        title: pericope.title,
        subtitle:
            '${pericope.book} ${pericope.startChapter}:${pericope.startVerse}',
        text: pericope.title,
        metadata: {
          'bookName': pericope.book,
          'chapter': pericope.startChapter,
          'verse': pericope.startVerse,
        },
      );
      corpus.add(item);
      addTokens(item.id, item.title);
    }
  }

  return IndexData(corpus, index);
}

List<SearchResult> _searchIsolate(SearchQueryArgs args) {
  final query = args.query.trim();
  if (query.isEmpty) return [];

  final queryLower = query.toLowerCase();
  final queryTokens = _tokenize(query);
  if (queryTokens.isEmpty) return [];

  final results = <SearchResult>[];

  // Dynamically index notes
  final noteCorpus = <SearchItem>[];
  final noteIndex = <String, List<int>>{};
  int nextNoteId = args.indexData.corpus.length;

  void addNoteTokens(int id, String text) {
    final tokens = _tokenize(text);
    for (final token in tokens.toSet()) {
      noteIndex.putIfAbsent(token, () => []).add(id);
    }
  }

  if (args.includeNotes) {
    for (final note in args.notes) {
      final item = SearchItem(
        id: nextNoteId++,
        type: SearchResultType.note,
        title: note.title,
        subtitle: 'Note • ${note.date}',
        text: note.content,
        metadata: {
          'title': note.title,
          'date': note.date,
          if (note.reference != null) 'reference': note.reference,
        },
      );
      noteCorpus.add(item);
      addNoteTokens(item.id, '${item.title} ${item.text}');
    }
  }

  // Helper for snippet
  String highlightSnippet(String text, String queryLower) {
    final index = text.toLowerCase().indexOf(queryLower);
    if (index == -1) {
      return text.length > 100 ? '${text.substring(0, 100)}...' : text;
    }

    final start = (index - 30).clamp(0, text.length);
    final end = (index + queryLower.length + 30).clamp(0, text.length);

    String snippet = text.substring(start, end);
    if (start > 0) snippet = '...$snippet';
    if (end < text.length) snippet = '$snippet...';

    return snippet;
  }

  // 0. Exact Reference Match (highest priority)
  if ((args.includeOt || args.includeNt) && args.bibleBooks != null) {
    final regex = RegExp(
        r'^((?:\d\s*)?[a-z]+(?:\s+[a-z]+)*)\s*(?:(\d+)[\s:.]*(\d+)?(?:-\d+)?)?$');
    final match = regex.firstMatch(queryLower);

    if (match != null) {
      final bookStr = match.group(1)?.trim() ?? '';
      final chapterStr = match.group(2);
      final verseStr = match.group(3);

      for (final book in args.bibleBooks!) {
        final nameLower = book.name.toLowerCase();
        final abbrevLower = book.abbreviation.toLowerCase();

        if (nameLower.startsWith(bookStr) || abbrevLower.startsWith(bookStr)) {
          int? chapter;
          int? verse;

          if (chapterStr != null) {
            chapter = int.tryParse(chapterStr);
            if (chapter != null) {
              if (verseStr == null && book.chapters.length == 1) {
                verse = chapter.clamp(1, book.chapters[0].verses.length);
                chapter = 1;
              } else {
                chapter = chapter.clamp(1, book.chapters.length);
              }
            }
          }

          if (chapter != null && verseStr != null) {
            verse = int.tryParse(verseStr);
            if (verse != null) {
              final maxVerse = book.chapters[chapter - 1].verses.length;
              verse = verse.clamp(1, maxVerse);
            }
          }

          String title = book.name;
          if (chapter != null) title += ' $chapter';
          if (verse != null) title += ':$verse';

          results.add(SearchResult(
            title: title,
            subtitle: 'Jump To',
            snippet:
                'Go to ${book.name} Chapter ${chapter ?? 1}${verse != null ? ' Verse $verse' : ''}',
            type: SearchResultType.reference,
            metadata: {
              'bookAbbrev': book.abbreviation,
              'bookName': book.name,
              'jumpTo': true,
              'chapter': chapter ?? 1,
              if (verse != null) 'verse': verse,
            },
          ));
        }
      }
    }
  }

  // 1. Predictive Prefix Matching via Inverted Index
  // For each token in the query, we find all documents that contain a word starting with that token.
  final index = args.indexData.invertedIndex;
  final corpus = args.indexData.corpus;

  // Start with null for intersection
  Set<int>? matchingIds;

  // Store matching metadata for ranking later
  final matchQuality = <int, int>{}; // id -> score (higher is better)

  const syns = {
    'saviour': ['saviour', 'savior'],
    'savior': ['saviour', 'savior'],
    'colour': ['colour', 'color'],
    'color': ['colour', 'color'],
    'favour': ['favour', 'favor'],
    'favor': ['favour', 'favor'],
    'honour': ['honour', 'honor'],
    'honor': ['honour', 'honor'],
    'labour': ['labour', 'labor'],
    'labor': ['labour', 'labor'],
    'neighbour': ['neighbour', 'neighbor'],
    'neighbor': ['neighbour', 'neighbor'],
    'isaac': ['isaac', 'issac'],
    'issac': ['isaac', 'issac'],
    'immanuel': ['immanuel', 'emmanuel'],
    'emmanuel': ['immanuel', 'emmanuel'],
    'judas': ['judas', 'jude'],
    'jude': ['judas', 'jude'],
    'elijah': ['elijah', 'elias'],
    'elias': ['elijah', 'elias'],
    'elisha': ['elisha', 'eliseus'],
    'eliseus': ['elisha', 'eliseus'],
    'messiah': ['messiah', 'messias'],
    'messias': ['messiah', 'messias'],
  };

  final sortedKeys = args.indexData.sortedKeys;

  for (final rawToken in queryTokens) {
    final currentTokenMatches = <int>{};
    final synTokens = syns[rawToken] ?? [rawToken];

    for (final token in synTokens) {
      // Exact matches
      if (index.containsKey(token)) {
        for (final id in index[token]!) {
          currentTokenMatches.add(id);
          matchQuality[id] = (matchQuality[id] ?? 0) + 10;
        }
      }
      if (noteIndex.containsKey(token)) {
        for (final id in noteIndex[token]!) {
          currentTokenMatches.add(id);
          matchQuality[id] = (matchQuality[id] ?? 0) + 10;
        }
      }

      // Prefix matches
      if (token.isNotEmpty && !args.exactMatch) {
        // Binary search for prefix in main index
        int low = 0;
        int high = sortedKeys.length - 1;
        int startIndex = sortedKeys.length;

        while (low <= high) {
          final int mid = (low + high) >> 1;
          if (sortedKeys[mid].compareTo(token) >= 0) {
            startIndex = mid;
            high = mid - 1;
          } else {
            low = mid + 1;
          }
        }

        for (int i = startIndex; i < sortedKeys.length; i++) {
          final key = sortedKeys[i];
          if (key.startsWith(token)) {
            if (key != token) {
              for (final id in index[key]!) {
                currentTokenMatches.add(id);
                matchQuality[id] = (matchQuality[id] ?? 0) + 1;
              }
            }
          } else {
            break; // Stop since list is sorted
          }
        }

        // Linear scan for noteIndex (it's small)
        for (final key in noteIndex.keys) {
          if (key != token && key.startsWith(token)) {
            for (final id in noteIndex[key]!) {
              currentTokenMatches.add(id);
              matchQuality[id] = (matchQuality[id] ?? 0) + 1;
            }
          }
        }

        // Fuzzy fallback: typo tolerance (off by default). Only when
        // exact+prefix found nothing for this token. Bounded scan:
        // same first letter, length within 2, edit distance <= 2,
        // first 30 candidate keys. Scores below prefix hits.
        if (currentTokenMatches.isEmpty &&
            args.fuzzyMatch &&
            !args.exactMatch &&
            token.length >= 4) {
          var found = 0;
          for (final key in sortedKeys) {
            if (found >= 30) break;
            if (key.isEmpty ||
                key[0] != token[0] ||
                (key.length - token.length).abs() > 2 ||
                key == token) {
              continue;
            }
            if (_levenshtein(key, token) <= 2) {
              for (final id in index[key]!) {
                currentTokenMatches.add(id);
                matchQuality[id] = (matchQuality[id] ?? 0) + 2;
              }
              found++;
            }
          }
        }
      }
    }

    if (matchingIds == null) {
      matchingIds = currentTokenMatches;
    } else {
      matchingIds = matchingIds.intersection(currentTokenMatches);
    }

    if (matchingIds.isEmpty) break;
  }

  if (matchingIds != null && matchingIds.isNotEmpty) {
    // Filter by requested types and gather items
    final matchedItems = <SearchItem>[];
    for (final id in matchingIds) {
      final SearchItem item;
      if (id >= corpus.length) {
        item = noteCorpus[id - corpus.length];
      } else {
        item = corpus[id];
      }
      if (item.type == SearchResultType.bible) {
        final isOt = item.metadata['isOt'] == true;
        if (isOt && !args.includeOt) continue;
        if (!isOt && !args.includeNt) continue;
      } else if (item.type == SearchResultType.commentary) {
        if (!args.includeCommentary) continue;
      } else if (item.type == SearchResultType.note) {
        if (!args.includeNotes) continue;
      }
      if (args.filterBook != null) {
        final bName = item.metadata['bookName'] ?? item.metadata['book'];
        if (bName != args.filterBook) continue;
      }
      matchedItems.add(item);
    }

    // Add Exact Phrase boosting and enforce exact match if requested
    for (int i = matchedItems.length - 1; i >= 0; i--) {
      final item = matchedItems[i];
      final isExact = item.text.toLowerCase().contains(queryLower) ||
          (item.type == SearchResultType.commentary &&
              '${item.title} ${item.metadata['source']}'
                  .toLowerCase()
                  .contains(queryLower));
      if (args.exactMatch && !isExact) {
        matchedItems.removeAt(i);
      } else if (isExact) {
        matchQuality[item.id] =
            (matchQuality[item.id] ?? 0) + 50; // Exact phrase = 50 pts
      }
    }

    // Sort by match quality descending
    matchedItems.sort((a, b) {
      final scoreA = matchQuality[a.id] ?? 0;
      final scoreB = matchQuality[b.id] ?? 0;
      return scoreB.compareTo(scoreA); // Highest first
    });

    // Take top 100
    for (final item in matchedItems.take(100)) {
      results.add(SearchResult(
        title: item.title,
        subtitle: item.subtitle,
        snippet: highlightSnippet(item.text, queryLower),
        type: item.type,
        metadata: item.metadata,
      ));
    }
  }

  // The 'reference' matches added at the beginning are implicitly at the top.
  return results;
}

class _WorkerSearchRequest {
  final String query;
  final List<PersonalNote> notes;
  final bool includeOt;
  final bool includeNt;
  final bool includeCommentary;
  final bool includeNotes;
  final bool exactMatch;
  final String? filterBook;
  final bool fuzzyMatch;
  final SendPort replyTo;

  const _WorkerSearchRequest({
    required this.query,
    required this.notes,
    required this.includeOt,
    required this.includeNt,
    required this.includeCommentary,
    required this.includeNotes,
    required this.exactMatch,
    required this.filterBook,
    required this.fuzzyMatch,
    required this.replyTo,
  });
}

void _searchWorkerEntry(({IndexBuildArgs args, SendPort readyTo}) init) {
  final indexData = buildIndexIsolate(init.args);
  final bibleBooks = init.args.bibleBooks;
  final inbox = ReceivePort();
  init.readyTo.send(inbox.sendPort);
  inbox.listen((msg) {
    if (msg is _WorkerSearchRequest) {
      try {
        final results = _searchIsolate(SearchQueryArgs(
          msg.query,
          indexData,
          bibleBooks,
          null,
          msg.notes,
          msg.includeOt,
          msg.includeNt,
          msg.includeCommentary,
          msg.includeNotes,
          msg.exactMatch,
          msg.filterBook,
          msg.fuzzyMatch,
        ));
        msg.replyTo.send(results);
      } catch (_) {
        msg.replyTo.send(const <SearchResult>[]);
      }
    }
  });
}

/// Long-lived worker isolate that builds [IndexData] once and keeps it
/// resident across queries, avoiding per-keystroke 30+ MB isolate copies.
class SearchWorker {
  final Isolate? _isolate;
  final SendPort? _workerPort;
  final Set<ReceivePort> _pending = {};
  bool _disposed = false;

  SearchWorker._(this._isolate, this._workerPort);

  factory SearchWorker.empty() => SearchWorker._(null, null);

  static Future<SearchWorker> spawn(IndexBuildArgs args) async {
    final readyPort = ReceivePort();
    final exitPort = ReceivePort();
    final isolate = await Isolate.spawn(
      _searchWorkerEntry,
      (args: args, readyTo: readyPort.sendPort),
      onExit: exitPort.sendPort,
    );
    final completer = Completer<SendPort>();
    final readySub = readyPort.listen((msg) {
      if (!completer.isCompleted) {
        completer.complete(msg as SendPort);
      }
    });
    final exitSub = exitPort.listen((_) {
      if (!completer.isCompleted) {
        completer.completeError(
          StateError('SearchWorker isolate exited before handshake'),
        );
      }
    });
    try {
      final workerPort = await completer.future;
      return SearchWorker._(isolate, workerPort);
    } catch (_) {
      isolate.kill(priority: Isolate.immediate);
      rethrow;
    } finally {
      await readySub.cancel();
      await exitSub.cancel();
      readyPort.close();
      exitPort.close();
    }
  }

  Future<List<SearchResult>> search({
    required String query,
    required List<PersonalNote> notes,
    required bool includeOt,
    required bool includeNt,
    required bool includeCommentary,
    required bool includeNotes,
    required bool exactMatch,
    String? filterBook,
    bool fuzzyMatch = false,
  }) async {
    final port = _workerPort;
    if (_disposed || port == null) return const <SearchResult>[];
    final reply = ReceivePort();
    _pending.add(reply);
    try {
      port.send(_WorkerSearchRequest(
        query: query,
        notes: notes,
        includeOt: includeOt,
        includeNt: includeNt,
        includeCommentary: includeCommentary,
        includeNotes: includeNotes,
        exactMatch: exactMatch,
        filterBook: filterBook,
        fuzzyMatch: fuzzyMatch,
        replyTo: reply.sendPort,
      ));
      final results = await reply.first as List<SearchResult>;
      return _disposed ? const <SearchResult>[] : results;
    } finally {
      _pending.remove(reply);
      reply.close();
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final reply in _pending.toList()) {
      reply.sendPort.send(const <SearchResult>[]);
    }
    _pending.clear();
    _isolate?.kill(priority: Isolate.immediate);
  }
}

class SearchEngine {
  final List<BibleBook>? bibleBooks;
  final Future<IndexData>? baseIndexFuture;
  final Future<SearchWorker>? workerFuture;
  final List<PersonalNote> notes;

  SearchEngine({
    this.bibleBooks,
    this.baseIndexFuture,
    this.workerFuture,
    this.notes = const [],
  });

  Future<List<SearchResult>> search(
    String query, {
    bool includeOt = true,
    bool includeNt = true,
    bool includeCommentary = true,
    bool includeNotes = true,
    bool exactMatch = false,
    String? filterBook,
    bool fuzzyMatch = false,
  }) async {
    if (workerFuture != null) {
      final worker = await workerFuture!;
      return worker.search(
        query: query,
        notes: notes,
        includeOt: includeOt,
        includeNt: includeNt,
        includeCommentary: includeCommentary,
        includeNotes: includeNotes,
        exactMatch: exactMatch,
        filterBook: filterBook,
        fuzzyMatch: fuzzyMatch,
      );
    }

    final indexData = await baseIndexFuture!;
    return _searchIsolate(
      SearchQueryArgs(
        query,
        indexData,
        bibleBooks,
        null,
        notes,
        includeOt,
        includeNt,
        includeCommentary,
        includeNotes,
        exactMatch,
        filterBook,
        fuzzyMatch,
      ),
    );
  }
}

@visibleForTesting
final searchWorkerVerseLoaderProvider =
    Provider<Future<List<Map<String, dynamic>>> Function(String)>(
  (_) => bibleDbService.getAllVerses,
);

final searchWorkerProvider = FutureProvider<SearchWorker>((ref) async {
  final bibleState = ref.watch(bibleProvider);
  final activeTranslation = ref.watch(activeTranslationProvider);
  final commentaryAsync = ref.watch(commentaryProvider);
  final pericopesMap = ref.watch(pericopesProvider);
  final loadVerses = ref.watch(searchWorkerVerseLoaderProvider);

  // Register cleanup before any await so rebuild/disposal during an async gap
  // never calls ref.onDispose on an unmounted Ref.
  var disposed = false;
  SearchWorker? activeWorker;
  ref.onDispose(() {
    disposed = true;
    activeWorker?.dispose();
  });

  // Don't build the index until Bible data is ready — avoids a pointless heavy
  // worker spawn that would immediately be disposed and re-triggered.
  if (bibleState.isLoading || bibleState.books.isEmpty) {
    return SearchWorker.empty();
  }

  final dbVerses = await loadVerses(activeTranslation);
  if (disposed) return SearchWorker.empty();

  final pericopes = pericopesMap.values
      .expand((e) => e)
      .where((p) =>
          p.translationId == null || p.translationId == activeTranslation)
      .toList();

  final worker = await SearchWorker.spawn(IndexBuildArgs(
    bibleState.books,
    dbVerses,
    commentaryAsync.asData?.value,
    pericopes,
    [], // Notes handled dynamically
  ));
  if (disposed) {
    worker.dispose();
    return SearchWorker.empty();
  }
  activeWorker = worker;
  return worker;
});

final searchEngineProvider = Provider<SearchEngine>((ref) {
  final bibleState = ref.watch(bibleProvider);
  final workerFuture = ref.watch(searchWorkerProvider.future);
  final notes = ref.watch(notesProvider);

  return SearchEngine(
    bibleBooks: bibleState.books,
    workerFuture: workerFuture,
    notes: notes,
  );
});
