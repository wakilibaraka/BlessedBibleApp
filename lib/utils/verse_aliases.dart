import '../data/bible_books.dart';

/// Book abbreviations as the content packs print them.
///
/// JFB and the older scans abbreviate almost every reference ("Heb 7:1",
/// "2Ti 3:5", "Re 1:1", "Ps 119:105"), so the verse linker cannot rely on the
/// canonical names alone. Aliases are case-sensitive on purpose: a lower-case
/// "am", "so" or "re" in running prose must never become a scripture link.
abstract final class VerseBookAliases {
  static const Map<String, String> _abbreviations = {
    'Ge': 'Genesis',
    'Gen': 'Genesis',
    'Gn': 'Genesis',
    'Ex': 'Exodus',
    'Exo': 'Exodus',
    'Exod': 'Exodus',
    'Le': 'Leviticus',
    'Lev': 'Leviticus',
    'Lv': 'Leviticus',
    'Nu': 'Numbers',
    'Num': 'Numbers',
    'Nm': 'Numbers',
    'De': 'Deuteronomy',
    'Deut': 'Deuteronomy',
    'Dt': 'Deuteronomy',
    'Jos': 'Joshua',
    'Josh': 'Joshua',
    'Jdg': 'Judges',
    'Judg': 'Judges',
    'Jg': 'Judges',
    'Ru': 'Ruth',
    'Rth': 'Ruth',
    '1Sa': '1 Samuel',
    '1Sam': '1 Samuel',
    '1 Sm': '1 Samuel',
    '1 Sam': '1 Samuel',
    '2Sa': '2 Samuel',
    '2Sam': '2 Samuel',
    '2 Sm': '2 Samuel',
    '2 Sam': '2 Samuel',
    '1Ki': '1 Kings',
    '1Kgs': '1 Kings',
    '1 Ki': '1 Kings',
    '2Ki': '2 Kings',
    '2Kgs': '2 Kings',
    '2 Ki': '2 Kings',
    '1Ch': '1 Chronicles',
    '1Chr': '1 Chronicles',
    '1 Chr': '1 Chronicles',
    '1 Chron': '1 Chronicles',
    '2Ch': '2 Chronicles',
    '2Chr': '2 Chronicles',
    '2 Chr': '2 Chronicles',
    '2 Chron': '2 Chronicles',
    'Ezr': 'Ezra',
    'Ne': 'Nehemiah',
    'Neh': 'Nehemiah',
    'Es': 'Esther',
    'Est': 'Esther',
    'Ps': 'Psalms',
    'Psa': 'Psalms',
    'Pss': 'Psalms',
    'Psalm': 'Psalms',
    'Pr': 'Proverbs',
    'Prov': 'Proverbs',
    'Ec': 'Ecclesiastes',
    'Eccl': 'Ecclesiastes',
    'Ecc': 'Ecclesiastes',
    'So': 'Song of Solomon',
    'Song': 'Song of Solomon',
    'Song of Songs': 'Song of Solomon',
    'Song of Sol': 'Song of Solomon',
    'Cant': 'Song of Solomon',
    'Isa': 'Isaiah',
    'Is': 'Isaiah',
    'Jer': 'Jeremiah',
    'La': 'Lamentations',
    'Lam': 'Lamentations',
    'Eze': 'Ezekiel',
    'Ezek': 'Ezekiel',
    'Ezk': 'Ezekiel',
    'Da': 'Daniel',
    'Dan': 'Daniel',
    'Dn': 'Daniel',
    'Ho': 'Hosea',
    'Hos': 'Hosea',
    'Joe': 'Joel',
    'Jol': 'Joel',
    'Am': 'Amos',
    'Ob': 'Obadiah',
    'Obad': 'Obadiah',
    'Jon': 'Jonah',
    'Jnh': 'Jonah',
    'Mic': 'Micah',
    'Mi': 'Micah',
    'Na': 'Nahum',
    'Nah': 'Nahum',
    'Hab': 'Habakkuk',
    'Zep': 'Zephaniah',
    'Zeph': 'Zephaniah',
    'Hag': 'Haggai',
    'Zec': 'Zechariah',
    'Zech': 'Zechariah',
    'Mal': 'Malachi',
    'Mt': 'Matthew',
    'Matt': 'Matthew',
    'Mr': 'Mark',
    'Mk': 'Mark',
    'Lu': 'Luke',
    'Lk': 'Luke',
    'Joh': 'John',
    'Jn': 'John',
    'Ac': 'Acts',
    'Ro': 'Romans',
    'Rom': 'Romans',
    '1Co': '1 Corinthians',
    '1Cor': '1 Corinthians',
    '1 Cor': '1 Corinthians',
    '2Co': '2 Corinthians',
    '2Cor': '2 Corinthians',
    '2 Cor': '2 Corinthians',
    'Ga': 'Galatians',
    'Gal': 'Galatians',
    'Eph': 'Ephesians',
    'Php': 'Philippians',
    'Phil': 'Philippians',
    'Col': 'Colossians',
    '1Th': '1 Thessalonians',
    '1Thess': '1 Thessalonians',
    '1 Th': '1 Thessalonians',
    '1 Thess': '1 Thessalonians',
    '2Th': '2 Thessalonians',
    '2Thess': '2 Thessalonians',
    '2 Th': '2 Thessalonians',
    '2 Thess': '2 Thessalonians',
    '1Ti': '1 Timothy',
    '1Tim': '1 Timothy',
    '1 Tim': '1 Timothy',
    '2Ti': '2 Timothy',
    '2Tim': '2 Timothy',
    '2 Tim': '2 Timothy',
    'Tit': 'Titus',
    'Phm': 'Philemon',
    'Philem': 'Philemon',
    'Heb': 'Hebrews',
    'Jas': 'James',
    '1Pe': '1 Peter',
    '1Pet': '1 Peter',
    '1 Pet': '1 Peter',
    '2Pe': '2 Peter',
    '2Pet': '2 Peter',
    '2 Pet': '2 Peter',
    '1Jo': '1 John',
    '1Joh': '1 John',
    '1 Jn': '1 John',
    '2Jo': '2 John',
    '2Joh': '2 John',
    '2 Jn': '2 John',
    '3Jo': '3 John',
    '3Joh': '3 John',
    '3 Jn': '3 John',
    'Jude': 'Jude',
    'Re': 'Revelation',
    'Rev': 'Revelation',
  };

  /// Print forms that can stand for either of two books. The first entry is
  /// the printer's usual meaning ("Cor." is the first epistle unless numbered),
  /// and an entry scoped to one of the books resolves to it, so "Jud 1:17" in
  /// a Jude commentary opens Jude rather than Judges.
  static const Map<String, List<String>> _ambiguous = {
    'Jud': ['Judges', 'Jude'],
    'Cor': ['1 Corinthians', '2 Corinthians'],
    'Pet': ['1 Peter', '2 Peter'],
    'Thess': ['1 Thessalonians', '2 Thessalonians'],
    'Tim': ['2 Timothy', '1 Timothy'],
    'Kin': ['1 Kings', '2 Kings'],
    'Kings': ['1 Kings', '2 Kings'],
  };

  static final Map<String, String> _byAlias = {
    for (final name in kBibleBookNames) name: name,
    ..._abbreviations,
    for (final entry in _ambiguous.entries) entry.key: entry.value.first,
  };

  /// Every recognised book spelling, longest first so "1 Corinthians" wins over
  /// "1 Cor" and "Song of Solomon" over "So".
  static final List<String> aliases = _byAlias.keys.toList()
    ..sort((a, b) => b.length.compareTo(a.length));

  /// Canonical book name for [alias], or null when it is not a book.
  static String? canonical(String alias) => _byAlias[alias];

  /// Every book [alias] can stand for, preferred meaning first.
  static List<String> candidates(String alias) {
    final group = _ambiguous[alias];
    if (group != null) return group;
    final name = canonical(alias);
    return name == null ? const [] : [name];
  }

  /// Spellings the OCR pass damaged inside the word rather than around it.
  static const Map<String, String> _ocrDamage = {
    'Rorn': 'Romans',
    'Mai': 'Malachi',
    'Mieah': 'Micah',
    'IPS': 'Psalms',
  };

  /// The base books that also exist in numbered editions, and the longest any
  /// of those editions runs. A chapter beyond it settles a fused digit as print
  /// damage: "2John 15:10" can only be John 15:10. (Only John is both a book
  /// name and a numbered set; the other families are covered by [_ambiguous].)
  static const Map<String, int> _numberedVariantMaxChapter = {'John': 5};

  /// Resolves a book spelling the linker does not know because a footnote
  /// digit or stray glyph is fused to it: "1Matt.", "JLuke", "2John", "1 Kin".
  ///
  /// [chapter] is the printed chapter, which is what tells a numbered book from
  /// its short epistles. Returns null whenever the repair would be a guess, so a
  /// damaged spelling stays plain text instead of opening the wrong passage.
  /// The printed text is not touched: only the link target is repaired.
  static String? resolveDamaged(String token, int chapter) {
    final exact = canonical(token);
    if (exact != null) return exact;

    final damaged = _ocrDamage[token];
    if (damaged != null) return damaged;

    if (token.length < 2) return null;
    final prefix = token[0];
    if (!'123JTI'.contains(prefix)) return null;
    final base = token.substring(1).trim();

    // "1 Kin" / "2 Kin": the digit picks one of the numbered books.
    final group = _ambiguous[base];
    if (group != null) {
      final numbered = group.where((name) => name.startsWith(prefix));
      return numbered.length == 1 ? numbered.single : null;
    }

    final book = canonical(base) ?? _ocrDamage[base];
    if (book == null) return null;
    final variantChapters = _numberedVariantMaxChapter[book];
    if (variantChapters != null && chapter <= variantChapters) {
      // It really could be the numbered book; do not guess.
      return null;
    }
    return book;
  }

  /// Chapter/verse expression after the book: "7", "7:1", "7:1-3", "7:1-8:2",
  /// "7:1, 10", "7:1, 10-12", and the print forms "ch. 7", "7 ver. 3",
  /// "ch. 7 v. 3".
  static const String numbersPattern = r'(?:ch(?:ap|apter)?\.?\s*)?\d+'
      r'(?::\d+(?:-(?:\d+:)?\d+)?(?:,\s*\d+(?::\d+)?)*)?'
      r'(?:\s*(?:ver(?:se)?\.?|vs\.?|v\.)\s*\d+(?:-(?:\d+:)?\d+)?)?';

  /// The same expression in canonical chapter:verse form, so a matched
  /// "ch. 7 v. 3" can be resolved even though the page keeps its own wording.
  static final RegExp _chapterWord = RegExp(r'^ch(?:ap|apter)?\.?\s*');
  static final RegExp _verseWord =
      RegExp(r'\s*(?:ver(?:se)?\.?|vs\.?|v\.)\s*(?=\d)');

  static String normalizeNumbers(String raw) => raw
      .replaceFirst(_chapterWord, '')
      .replaceAllMapped(_verseWord, (_) => ':')
      .trim();
}
