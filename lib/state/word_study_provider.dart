import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/bible_database_service.dart';
import '../utils/word_study.dart';

typedef WordStudyStrongsKey = ({int bookNumber, int chapter, int verse});

/// Strong's words for one verse, read from the installed KJV-with-Strong's
/// pack. Returns an empty map when the pack is missing or unreadable.
final wordStudyStrongsProvider =
    FutureProvider.family<Map<String, List<String>>, WordStudyStrongsKey>(
        (ref, key) async {
  try {
    final verses = await bibleDbService.getChapter(
      'kjv_strongs',
      key.bookNumber,
      key.chapter,
    );
    for (final verse in verses) {
      if (verse.number == key.verse) return strongsWordsInVerse(verse.text);
    }
  } catch (_) {
    // Pack not installed: the Word Study tab still shows terms and concordance.
  }
  return const {};
});
