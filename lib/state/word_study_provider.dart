import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/bible_database_service.dart';
import '../utils/word_study.dart';

typedef WordStudyStrongsKey = ({int bookNumber, int chapter, int verse});

/// Strong's words for one verse, read from the core KJV Strong's table.
/// Returns an empty map when the verse has no tags or the table is unavailable.
final wordStudyStrongsProvider =
    FutureProvider.family<Map<String, List<String>>, WordStudyStrongsKey>(
        (ref, key) async {
  try {
    final tagged = await bibleDbService.getKjvStrongsVerse(
      key.bookNumber,
      key.chapter,
      key.verse,
    );
    if (tagged != null) return strongsWordsInVerse(tagged);
  } catch (_) {
    // Leave the Word Study tab usable with its terms and concordance links.
  }
  return const {};
});
