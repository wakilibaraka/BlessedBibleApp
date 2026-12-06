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
