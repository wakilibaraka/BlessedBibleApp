# Commentary entries that needed re-import

The 22 entries below were corrupt at the word level: the scan had turned whole
words into character soup, welded page numbers and running heads into
sentences, and stripped the words out of footnote references. They were
deliberately left **untouched** by `tool/clean_commentary.py --mechanical`,
because a half-cleaned copy only hides the damage.

They have now been **re-imported** from clean digital editions of the same
volumes, and the pack passes its data tests with a guard against the damage
returning (`test/commentary_data_test.dart`, *the re-imported entries carry no
scanner damage*).

## Sources used

| volume | clean edition |
|---|---|
| The Desire of Ages | Ellen G. White Estate text of the 1898 book (archive.org `en_da_202102`, `en_DA_djvu.txt`) |
| Patriarchs and Prophets | the 1890 book (archive.org `PatriarchsAndProphets_20180713`) |

Each entry keeps its id, `source`, scope and paragraph, and its readable text is
untouched — including the 1898 spellings (`practises`, `fulness`, `to-day`). Only
damaged spans were rewritten with the published words, and leaked page furniture
was dropped. Where the scan had swallowed a footnote marker (`them."1`), the
reference the note pointed to was restored in place (`them." Mark 9:3.`).

## What was repaired

| # | id | volume | scope | repaired |
|---|---|---|---|---|
| 1 | `c_da_0089988b` | Desire of Ages | book (Matthew) | `s,coinmg.ha4--been` → `coming had been`; `"fame"` → `"time"`; footnote markers → `Mark 1:14, 15.`, `Daniel 9:27.`, `Matthew 24:15.` and the rest; `sixtynine` → `sixty-nine`; footnote dump and page numbers dropped |
| 2 | `c_da_5966d52c` | Desire of Ages | book (Mark) | `r;uii-l` → `Daniel`; `i.vcvy` → `every`; `n /poses` → `purposes`; `?ikness` → `darkness`; `1 Gal. 4:4,5. 2Eze. 12:22.` → `sojourning should be four hundred years.`; markers restored; footnote dumps and two stray lines from other pages (the harps-on-the-willows quotation, a Babylonian-captivity sentence) dropped, each of which the scan had pushed into the middle of an unrelated sentence |
| 3 | `c_da_991f644d` | Desire of Ages | book (Matthew) | `]IS` → `His`; markers → `Psalm 65:6; 95:5.`, `John 8:28…`, `Malachi 4:2.`, `Isaiah 14:13, 14.` and the rest; `John 216` → `John 3:16`; `1 Timothy 3:16`; TOC dump, footnote dumps and the stray `R.` dropped |
| 4 | `c_da_b8569e76` | Desire of Ages | book (John) | `th.at.it` → `that it`; markers → `Psalm 119:9, 11.` and the rest; `when alone !Job 28:28.` → `when alone with nature and with God.`; `Page in.` and the `Days of Conflict` running head dropped |
| 5 | `c_th_06e5090d` | Desire of Ages | John 3 | `fJICODEMUS` → `Nicodemus`; stray `fij` dropped; `end j:o His work` → `end to His work` |
| 6 | `c_th_0b0e7ca6` | Desire of Ages | John 4:52 | `Canawas` → `Cana was`; `'the homeward journey. "; It was` → `the homeward journey. It was`; `that t reached` → `that he reached`; `thatl` → `that!`; `Hie. sr nth hour` → `the seventh hour`; `falK-r's` → `father's`; `dymr;` → `dying`; `Jairrio-"` → `hurries` |
| 7 | `c_th_19b5452b` | Desire of Ages | Luke 19:32 | `b ut` → `but`; stray footnote marker `a` dropped; `enricliing` → `enriching`; `wha;t` → `what` |
| 8 | `c_th_30d6af90` | Desire of Ages | Matthew 27:31 | markers → `Mark 9:3.`, `Revelation 19:16.`, `Revelation 6:16, 17.`; footnote dump and `Ik.LisLij` dropped; `arid` → `and`; `warringagainst` → `warring against` |
| 9 | `c_th_4b11de6c` | Desire of Ages | Luke 2:15 | `life's peril, He` → `peril. He`; `" Herein` → `"Herein`; `0 earth` → `O earth`; `y$JF,v` dropped |
| 10 | `c_th_4f247427` | Desire of Ages | Matthew 4:4 | `hdld` → `hold`; `us;/"`, `?-/`, `God/`, `temptation./` restored to quotes and full stops; `ItJ.sjjmtten` → `It is written` |
| 11 | `c_th_813190cb` | Desire of Ages | John 2:3 | the section heading `"They have no Wine."` pulled out of the middle of a quotation; `struck 1 Ex, 20 : 12. 147` → `struck` with `Exodus 20:12.` at its own note; `Everythingwas held m abeyance to H:s` → `Everything was held in abeyance to His` |
| 12 | `c_th_8249134f` | Desire of Ages | Matthew 2:6 | markers → `Numbers 24:17.`, `(Hebrews 11:8)`; the trailing `1 Num. ' 2Heb.n:8.` replaced with the sentence it had cut off (`and the conviction deepened that they were divinely guided.`) |
| 13 | `c_th_aabd1822` | Desire of Ages | Matthew 28:11 | `telling Jhose Whom they met the Wonderful r eWs.Jl 782` → `They hurried on to the city, telling those whom they met the wonderful news.`; `slept1'` → `slept."` |
| 14 | `c_th_b2ec8589` | Desire of Ages | Luke 2:15 | `1 Micah 5:2, margin. h.ng" Co. … tne entire length … " UNTO YOU. 47` debris dropped, leaving `Had the leaders in Israel been true to their trust` |
| 15 | `c_th_b5fb54fd` | see note | Luke 24:44 | `See Rev.` → `See Rev. 6:12.`; `described in Rev.` → `described in Rev. 6:13.`; the garbled chart of the 1260 days removed |
| 16 | `c_th_bb4f744e` | Desire of Ages | John 13:1 | duplicated `"The moon is shining bright … grape-Vir e.JI` insertion removed; `1Matt. 26:32. 6/5` → `Matthew 26:32.`; `"T am the true Vine` → `"I am the true Vine` |
| 17 | `c_th_bd6b5d00` | Desire of Ages | Luke 2:18 | `" He sav/ the White-robed priests perform ing …" 79` insertion dropped; `.bringto` → `bring to`; `learned merv;J` → `learned men.`; `conceived o£` → `conceived of` |
| 18 | `c_th_c286c1e2` | Desire of Ages | Luke 10:21 | `neglect If` → `neglect. If`; `1 John 15:17; 13-34. i John 2:6. 3Matt. io:S. Gal. 6.1. 505` footnote dump → `Galatians 6:1.` |
| 19 | `c_th_cb2a8dfb` | Desire of Ages | John 3:26 | `fulfilled hfe mission` → `his`; `the Lord l. 2:9, 10, R.V. fR.V. 182 brings` → `the Lord brings`; `decrease.' t` → `decrease."` |
| 20 | `c_th_34f3950a` | Desire of Ages | John 3:15 | `jNicodemus` → `Nicodemus`; `life/ "t '-Here` → `life." Here`; `God a. 64:6; Ps. 51:10; £26.36:26, 27. "As Moses … lifted up-" 175 directed Moses` → `God directed Moses` |
| 21 | `c_pa_81440772` | Patriarchs and Prophets | Genesis 3:24 | `divine love … p.p.P.a. and wisdom.` → `the expression of divine love and wisdom.` |
| 22 | `c_pa_e07d5c12` | Patriarchs and Prophets | Genesis 4:11 | `twinkling of ah eye` → `an eye`; trailing `it men meena ne ccliaieiaiet` dropped |

## Still to do

* **Entry 15 is mislabelled.** `c_th_b5fb54fd` is filed under *The Desire of Ages*
  at Luke 24:44, but its passage is Uriah Smith's *Daniel and the Revelation*
  (the dark day of 1780 and the meteors of 1833, Revelation 6). Its text is
  repaired, but no clean edition of the passage as printed was found, so the
  chart of the 1260 days it reproduced could not be recovered; the chart and its
  lead-in sentence were removed rather than guessed at. Changing its `source`
  and scope is a separate content decision.
* Word-level mis-reads in entries *not* listed here (for example `tne` for
  "the") are outside both the mechanical pass and this re-import. They are worth
  a separate sweep against a dictionary of the era.

## Verse links still left plain

`VerseLinker.parse` was run over every entry of both shipped packs
(`commentary.json` and `jfb.json.gz`). These citations still do not become
tappable. Each one stays plain **on purpose**: either the printed text does not
say which passage it means, or it names a book the app does not ship, or it is
not a scripture citation at all. Linking one would need a guess.

### Book-less citations — 26 occurrences

**Not scripture: a chapter of a historian or other book (12).** The word
`chap.` / `ch.` belongs to a human work, not a Bible book, so the linker
cannot take it as the entry's scope book.

| id | scope | printed |
|---|---|---|
| `c_ms96p8je_w15db` | Daniel 7:23 | `"History of the Reformation," Vol. I, chap. 1` |
| `c_ms96p8je_w15db` | Daniel 7:23 | `Mosheim, cent. 4, part 2, chap. 4` |
| `c_ms96rz7g_l6uhf` | Daniel 8:9 | `Josephus's Antiquities, book 12, chap. 10` |
| `c_ms97aiqs_eesr5` | Daniel 11:23 | `Josephus's Antiquities, book 12, chap. 10, sec. 6` |
| `c_ms97aiqs_fy948` | Daniel 11:14 | `Ancient History, Book 18, chap. 50` |
| `c_ms97eln3_9syf4` | Daniel 11:38 | `Scott's Napoleon, Vol. 1, Ch. 17` |
| `c_ms97lapg_ar3an` | Revelation 6:5 | `Ecclesiastical History, 4th cent., part 2, chap. 3` |
| `c_egw_acts_3_1_11` | Acts 3:1 | `History of the Reformation, b. 13, ch. 5` |
| `c_egw_acts_24_1_0` | Acts 24:1 | `Tacitus, History, ch. 5` |
| `jfb_54_003_002` | 1 Timothy 3:2 | `Colbo, ch. 65` |
| `jfb_66_003_012` | Revelation 3:12 | `Decline and Fall, ch. 64` |
| `jfb_66_020_002` | Revelation 20:2 | `Aquinas on ch. 11` |

*Fix at import:* none needed for linking — these should stay plain. (A clean
re-import may spell the source out in full for the reader, but that is a text
edit, not a link.)

**Hebrews topic entries that name no chapter (3).** The scope is the book
`Hebrews` with no chapter, and the entry never prints one, so the bare verse
numbers have nothing to resolve against.

| id | scope | printed |
|---|---|---|
| `c_msaz9ncr_gnagm` | Hebrews (topic, no chapter) | `Verses 15-17` |
| `c_msaz9ncr_gnagm` | Hebrews (topic, no chapter) | `Verses 19-21` |
| `c_msaz9ncr_gnagm` | Hebrews (topic, no chapter) | `Verses 24-29` |

*Fix at import:* restore the chapter these verses belong to (the source
quotes a passage with chapter numbers stripped), or set the scope to the
chapter being discussed.

**`Verse N` with no book and no chapter in scope (2).** The entry's scope has
neither a book nor a chapter (only a topic), and the text names no book
either.

| id | scope | printed |
|---|---|---|
| `c_msb315h4_ueto9` | topic, no book or chapter | `Verse 23` |
| `c_msb315h4_ueto9` | topic, no book or chapter | `Verse 17` |

*Fix at import:* set the entry's scope (book and chapter) to the passage it
comments on, or restore the missing book/chapter in the sentence.

**`Rev. Ver.` margin notes, not a verse (2).** `Rev. Ver.` marks the Revised
Version; the digit after it belongs to the next citation (`1 Tim. 5:19`,
`1 Sam. 16:18`), which does link. The linker ignores the note itself.

| id | scope | printed |
|---|---|---|
| `c_pp_d97d9caa` | Joshua (book) | `Num. 12:1, Rev. Ver. 1 Tim. 5:19` |
| `c_pp_e0fa24af` | Joshua (book) | `1 Sam. 17:34, 35, Rev. Ver. 1 Sam. 16:18` |

*Fix at import:* none — the real citation already links; the leftover is the
margin note `Rev. Ver. 1`.

**`Verses` before a chapter:verse shape (2).** `Verses 14:42` looks like a
chapter and verse with the plural keyword, so the linker treats it as a
chapter:verse shape, not a verse of the current chapter.

| id | scope | printed |
|---|---|---|
| `c_pr_e4c224d9` | 1 Kings 6:12 | `Verses 14:42` |
| `c_pr_0b42eeb7` | 2 Kings 9:27 | `Verses 12:19` |

*Fix at import:* restore the intended form (a book with chapter:verse, or
`verse 42` in the chapter it belongs to).

**Bare abbreviated `chap.` / `Ch.` (3).** The linker skips bare `chap. N` /
`ch. N` because it is as often a human book part as a Bible chapter.

| id | scope | printed |
|---|---|---|
| `mhcc_02_020` | Exodus 20 | `to the end of chap. 23` |
| `jfb_04_026_064` | Numbers 26:64 | `Chap. 1` (column header of a census table) |
| `jfb_04_026_064` | Numbers 26:64 | `Chap. 26` (column header of a census table) |

*Fix at import:* in `mhcc_02_020` spell it out as `chapter 23` so it links
(Exodus 23). The two JFB `Chap.` headers are table labels, not citations, and
should stay plain.

**OCR-broken keyword before a number (2).** A full stop after the keyword
separates it from a numbered list item, not a verse, so the linker does not
parse it.

| id | scope | printed |
|---|---|---|
| `mhcc_20_001` | Proverbs 1 | `opening verses. 1. The Proverbs of Solomon` |
| `jfb_23_044_intro` | Isaiah 44 | `Continuation of the Previous Chapter. 1-5. Yet—` |

*Fix at import:* none — both numbers are paragraph/outline numbers, not
verses.

### Abbreviations — 35 occurrences / 15 spellings

**Books the app does not ship (13).** The spelling is correct and the book is
real, but the app has no text or book list entry for it, so no link target
exists.

| spelling | count | entries (scope) and printed form |
|---|---|---|
| `Enoch` | 7 | `jfb_65_001_intro` (Jude): `Enoch 60:13`, `Enoch 48:2`, `Enoch 61:10-13`, `Enoch 48:3`, `Enoch 60:10`, `Enoch 93:8`, `Enoch 103:5` |
| `Wisdom` | 4 | `jfb_23_041_007` (Isaiah 41): `Wisdom 13:15`; `jfb_23_044_013` (Isaiah 44): `Wisdom 13:15`; `jfb_58_001_003` (Hebrews 1): `Wisdom 7:25`; `jfb_58_002_014` (Hebrews 2): `Wisdom 2:24` |
| `Tobit` | 1 | `jfb_66_008_002` (Revelation 8): `Tobit 12:15` |
| `2 Esdras` | 1 | `c_ms97eln3_80v4i` (Revelation 2): `2 Esdras 7:26` |

*Fix at import:* none for these links unless the app starts shipping these
books (then add them to `VerseBookAliases` / the book list). If the next import
only carries protocanonical books, these passages can stay as printed.

**Fused footnote digits / damaged book spelling (14).** The token itself is
damaged, and it can honestly stand for more than one book, so the linker does
not guess.

| spelling | count | entries (scope) and printed form | why it cannot link |
|---|---|---|---|
| `1John` | 4 | `c_th_4c9530cc` (Matthew 15): `1John 3:36`; `c_th_6afa58d8` (Luke 17): `1John 1:14`; `c_th_52bf00df` (Luke 22): `1John 1:29`; `c_th_98792880` (Matthew 26): `1John 2:19` | Could be 1, 2 or 3 John; the chapter is within all three |
| `JJohn` | 2 | `c_da_774ba0cc` (Mark): `JJohn 3:14`, `JJohn 2:19` | The `J` is a fused footnote digit; still could be 1, 2 or 3 John |
| `1 JJohn` | 1 | `c_th_c7cc4de4` (Matthew 26): `1 JJohn 16:32` | Two fused glyphs before John; not a book spelling |
| `Peter` | 7 | `c_da_0089988b` (Matthew): `Peter 1:11`; `c_th_1a8f8982` (John 5): `Peter 2:21`; `c_th_24c71144` (John 8): `Peter 1:19`; `c_th_26f60371` (Matthew 8): `Peter 3:9`; `c_th_9e36a79e` (Matthew 16): `Peter 4:12`; `c_th_a10c79c6` (Matthew 16): `Peter 2:3-5`; `c_th_d0804fdc` (Mark 13): `Peter 3:4` | The leading `1` or `2` is missing (`i Peter` / `2i Peter` in the scan), so it cannot be 1 Peter or 2 Peter |

*Fix at import:* re-import these from a clean edition so the footnote markers
are not fused into the reference: restore `1 Peter` / `2 Peter` in the seven
`Peter` entries, and `1 John` / `John` (as the source prints) in the `1John`,
`JJohn` and `1 JJohn` entries. (Entries with `1John 6:53`, `1John 13:27`,
`1John 19:30`, `JJohn 13:36` and `JJohn 19:30` already link: their chapter is
larger than any of the short epistles can hold, so the repair is provable.)

**Prose fragments and page-marker debris (8).** A stray word carries the
number of the next word or a footnote, not a book name.

| spelling | count | entries (scope) and printed form | what the text probably meant |
|---|---|---|---|
| `Verses` | 2 | `c_pr_e4c224d9` (1 Kings 6:12): `Verses 14:42`; `c_pr_0b42eeb7` (2 Kings 9:27): `Verses 12:19` | A chapter:verse printed after the word `Verses` (see the book-less list) |
| `Lord` | 1 | `c_th_59a27f46` (Matthew 11): `The Lord 11:28-30` | `Matthew 11:28-30` (page number/footnote split the sentence) |
| `His` | 1 | `c_th_50325b87` (Matthew 17): `His 17:1-8` | `Matthew 17:1-8` |
| `The` | 1 | `c_th_6ac5d65e` (John 10): `The 34:4-` | Page-marker debris, not a citation |
| `He` | 1 | `c_th_8391a6d6` (Matthew 19): `But He 19:13-15` | `Matthew 19:13-15` |
| `Christ` | 1 | `c_th_78ec84a0` (Matthew 28): `concerning Christ 28:16-20` | `Matthew 28:16-20` |
| `Timothy` | 1 | `c_pa_6f80645b` (Genesis 19): `Timothy 6:9` | `1 Timothy 6:9` (the leading `1` was lost) |

*Fix at import:* re-import these Desire of Ages entries from the clean edition
so the footnote/page number is separated from the prose, and restore the
missing leading digit in `1 Timothy 6:9`. The `The 34:4-` fragment should be
dropped as page debris.

### Follow-up pass

Four damaged citations were restored where the surrounding text identifies the passage: `c_da_0089988b` (1 Peter 1:11), `c_th_c7cc4de4` (John 16:32), `c_th_98792880` (John 2:19, 21), and `c_pa_6f80645b` (1 Timothy 6:9). The tables above are the original scan, not a claim that every row is still unlinked. The remaining uncertain text still needs a clean source.

The original abbreviation scan did not count Maccabees: 42 references to 1 Maccabees, 26 to 2 Maccabees and one to 3 Maccabees remain plain because these books are not shipped.

### Original scan totals

| check | before | after | left |
|---|---|---|---|
| roman-numeral citations unanswered | 0 | 0 | 0 |
| chapter-less citations unlinked | 47 | 26 | 26 (listed above) |
| abbreviated references unlinked | 155 occurrences / 83 spellings | 35 / 15 | 35 / 15 (listed above) |
