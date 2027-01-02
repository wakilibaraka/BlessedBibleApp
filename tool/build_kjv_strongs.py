#!/usr/bin/env python3
"""Build the bundled KJV Strong's overlay in the core Bible database.

Reads the plain KJV text already in assets/bible/bible.db.gz and the public
domain eBible.org "King James Version with Strong's numbers" USFM source
(eng-kjv2006, https://ebible.org/Scriptures/eng-kjv2006_usfm.zip).

The output is a `strongs_verses` table keyed by book/chapter/verse. Its text
is the existing KJV verse text with Strong's tags (`[H7225]`, `[G25]`) added
after the tagged words. Stripping the tags gives back the plain KJV text
byte-for-byte, so the app keeps one KJV translation: plain by default, with
Strong's numbers as a display option. No separate KJV-with-Strong's download
is needed.

Usage:
  python3 tool/build_kjv_strongs.py [--zip path/to/eng-kjv2006_usfm.zip]
                                    [--core path/to/bible.db.gz]
                                    [--out path/to/bible.db.gz]
"""
import argparse
import difflib
import gzip
import hashlib
import os
import re
import shutil
import sqlite3
import sys
import tempfile
import urllib.request
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
USFM_URL = "https://ebible.org/Scriptures/eng-kjv2006_usfm.zip"
USFM_SHA256 = "66d1480f2ce891547d0006cde812eafca759876d74d928b161770475a1e2e56e"
USFM_BOOKS = (
    "GEN", "EXO", "LEV", "NUM", "DEU", "JOS", "JDG", "RUT", "1SA", "2SA",
    "1KI", "2KI", "1CH", "2CH", "EZR", "NEH", "EST", "JOB", "PSA", "PRO",
    "ECC", "SNG", "ISA", "JER", "LAM", "EZK", "DAN", "HOS", "JOL", "AMO",
    "OBA", "JON", "MIC", "NAM", "HAB", "ZEP", "HAG", "ZEC", "MAL", "MAT",
    "MRK", "LUK", "JHN", "ACT", "ROM", "1CO", "2CO", "GAL", "EPH", "PHP",
    "COL", "1TH", "2TH", "1TI", "2TI", "TIT", "PHM", "HEB", "JAS", "1PE",
    "2PE", "1JN", "2JN", "3JN", "JUD", "REV",
)
BOOK_NUMBERS = {book: index + 1 for index, book in enumerate(USFM_BOOKS)}
TAG_RE = re.compile(r"\[[HG]\d+\]")
WORD_RE = re.compile(r"[A-Za-z]+(?:['’-][A-Za-z]+)*")
STRONGS_ID_RE = re.compile(r"([HG])0*(\d+)")


def normalize_word(word):
    return re.sub(r"[^a-z0-9]", "", word.lower())


def parse_usfm_tokens(line):
    """Return ordered (word, [strongs ids]) for one USFM verse line."""
    line = re.sub(r"\\f\s.*?\\f\*", "", line)
    line = line.replace("¶", "")
    words = []
    text_buffer = []

    def flush_text():
        for match in WORD_RE.finditer("".join(text_buffer)):
            words.append((match.group(0), []))
        text_buffer.clear()

    i = 0
    while i < len(line):
        if line[i] != "\\":
            text_buffer.append(line[i])
            i += 1
            continue
        marker_match = re.match(r"\\([+a-zA-Z0-9]+)(\*?)", line[i:])
        if not marker_match:
            i += 1
            continue
        marker = marker_match.group(1)
        closing = bool(marker_match.group(2))
        i += len(marker_match.group(0))
        if marker in ("w", "+w") and not closing:
            end = re.search(r"\\\+?w\*", line[i:])
            body = line[i:i + end.start()] if end else line[i:]
            i += end.end() if end else len(line) - i
            word_text = body
            attrs = ""
            if "|" in body:
                word_text, attrs = body.split("|", 1)
            ids = []
            strong_match = re.search(r'strong="([^"]+)"', attrs)
            if strong_match:
                for raw_id in strong_match.group(1).split():
                    id_match = STRONGS_ID_RE.match(raw_id)
                    if id_match:
                        ids.append(id_match.group(1) + id_match.group(2))
            flush_text()
            group_words = [m.group(0) for m in WORD_RE.finditer(word_text)]
            for index, word in enumerate(group_words):
                words.append((word, ids if index == len(group_words) - 1 else []))
            continue
        # Supplied words, red letter, divine names and other wrappers only
        # contribute their inner words. Footnotes were removed above.
        if marker in ("p", "q1", "q2", "q3", "m", "b", "s1", "s2", "s3", "d",
                      "sp", "li1", "li2"):
            if i < len(line) and line[i] == " ":
                i += 1
    flush_text()
    return words


def read_usfm_tokens(zip_path):
    verses = {}
    with zipfile.ZipFile(zip_path) as archive:
        for name in sorted(archive.namelist()):
            match = re.search(r"-(.+?)eng-kjv2006\.usfm$", name)
            if not match:
                continue
            code = match.group(1)
            if code not in BOOK_NUMBERS:
                raise SystemExit(f"unknown USFM book {code} in {name}")
            book = BOOK_NUMBERS[code]
            chapter = 0
            with archive.open(name) as handle:
                for raw_line in handle:
                    line = raw_line.decode("utf-8-sig").rstrip("\n")
                    chapter_match = re.match(r"\\c\s+(\d+)", line)
                    if chapter_match:
                        chapter = int(chapter_match.group(1))
                        continue
                    verse_match = re.match(r"\\v\s+(\d+)\s?(.*)$", line)
                    if not verse_match:
                        continue
                    verses[(book, chapter, int(verse_match.group(1)))] = \
                        parse_usfm_tokens(verse_match.group(2))
    return verses


def merge_verse(kjv_text, ewords):
    """Insert eBible Strong's tags into the existing KJV text."""
    kmatches = list(WORD_RE.finditer(kjv_text))
    knorm = [normalize_word(match.group(0)) for match in kmatches]
    enorm = [normalize_word(word) for word, _ in ewords]
    matcher = difflib.SequenceMatcher(None, knorm, enorm, autojunk=False)
    e_to_k = {}
    for k_start, e_start, size in matcher.get_matching_blocks():
        for offset in range(size):
            e_to_k[e_start + offset] = k_start + offset

    tags_by_kword = {}
    unmatched = 0
    for e_index, (_, ids) in enumerate(ewords):
        if not ids:
            continue
        k_index = e_to_k.get(e_index)
        if k_index is None:
            unmatched += len(ids)
            continue
        tags_by_kword.setdefault(k_index, []).extend(ids)

    pieces = []
    last = 0
    for k_index, match in enumerate(kmatches):
        pieces.append(kjv_text[last:match.end()])
        ids = tags_by_kword.get(k_index)
        if ids:
            unique = []
            for tag_id in ids:
                if not unique or unique[-1] != tag_id:
                    unique.append(tag_id)
            pieces.append("".join(f"[{tag_id}]" for tag_id in unique))
        last = match.end()
    pieces.append(kjv_text[last:])
    merged = "".join(pieces)
    assert TAG_RE.sub("", merged) == kjv_text
    return merged, unmatched


def build(zip_path, core_gz, out_gz):
    with tempfile.TemporaryDirectory(prefix="kjv_strongs_") as temp_dir:
        temp = Path(temp_dir)
        core_path = temp / "core.db"
        if core_gz.suffix == ".gz":
            with gzip.open(core_gz, "rb") as source, \
                    open(core_path, "wb") as target:
                shutil.copyfileobj(source, target)
        else:
            shutil.copyfile(core_gz, core_path)

        usfm = read_usfm_tokens(zip_path)
        if len(usfm) != 31102:
            raise SystemExit(f"expected 31102 USFM verses, got {len(usfm)}")

        con = sqlite3.connect(core_path)
        try:
            kjv = {
                (b, c, v): text
                for b, c, v, text in con.execute(
                    "SELECT book_number, chapter, verse, text FROM verses "
                    "WHERE translation_id = 'kjv'")
            }
            if len(kjv) != 31102:
                raise SystemExit(f"expected 31102 KJV verses, got {len(kjv)}")
            missing = sorted(set(kjv) - set(usfm))
            if missing:
                raise SystemExit(f"USFM missing KJV verses: {missing[:5]}")
            lexicon = {row[0] for row in
                       con.execute("SELECT id FROM strongs_lexicon")}
            con.execute("DROP TABLE IF EXISTS strongs_verses")
            con.execute(
                "CREATE TABLE strongs_verses ("
                "book_number INTEGER NOT NULL, "
                "chapter INTEGER NOT NULL, "
                "verse INTEGER NOT NULL, "
                "text TEXT NOT NULL, "
                "PRIMARY KEY (book_number, chapter, verse)) WITHOUT ROWID")
            merged_rows = []
            total_tags = 0
            unmatched_tags = 0
            empty_verses = []
            for key in sorted(kjv):
                merged, unmatched = merge_verse(kjv[key], usfm[key])
                unmatched_tags += unmatched
                ids = TAG_RE.findall(merged)
                total_tags += len(ids)
                bad = [tag_id[1:-1] for tag_id in ids
                       if tag_id[1:-1] not in lexicon]
                if bad:
                    raise SystemExit(f"{key}: unknown Strong's ids {bad[:5]}")
                if not ids:
                    empty_verses.append(key)
                merged_rows.append((*key, merged))
            con.executemany(
                "INSERT INTO strongs_verses VALUES (?, ?, ?, ?)", merged_rows)
            con.commit()
            if total_tags < 340000:
                raise SystemExit(f"too few Strong's tags: {total_tags}")
            if con.execute("PRAGMA quick_check").fetchone()[0] != "ok":
                raise SystemExit("database quick_check failed")
            con.execute("VACUUM")
            print(f"strongs_verses: {len(merged_rows)} verses, "
                  f"{total_tags} tags, {unmatched_tags} source tags skipped, "
                  f"{len(empty_verses)} verses without tags")
            if empty_verses:
                print("  no-tag verses:", empty_verses)
        finally:
            con.close()

        out_gz.parent.mkdir(parents=True, exist_ok=True)
        temp_out = temp / out_gz.name
        with open(core_path, "rb") as source, open(temp_out, "wb") as raw_out:
            with gzip.GzipFile(fileobj=raw_out, mode="wb", mtime=0,
                               compresslevel=9) as target:
                shutil.copyfileobj(source, target)
        os.replace(temp_out, out_gz)
        digest = hashlib.sha256(out_gz.read_bytes()).hexdigest()
        print(f"wrote {out_gz} ({out_gz.stat().st_size / (1 << 20):.2f} MB, "
              f"sha256 {digest})")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--zip")
    parser.add_argument("--core", default=str(ROOT / "assets/bible/bible.db.gz"))
    parser.add_argument("--out", default=str(ROOT / "assets/bible/bible.db.gz"))
    args = parser.parse_args()

    zip_path = Path(args.zip) if args.zip else None
    if zip_path is None:
        with tempfile.TemporaryDirectory(prefix="kjv_usfm_") as temp_dir:
            zip_path = Path(temp_dir) / "eng-kjv2006_usfm.zip"
            req = urllib.request.Request(
                USFM_URL, headers={"User-Agent": "blessed-bible-builder/1.0"})
            with urllib.request.urlopen(req, timeout=120) as response:
                zip_path.write_bytes(response.read())
            sha = hashlib.sha256(zip_path.read_bytes()).hexdigest()
            if sha != USFM_SHA256:
                raise SystemExit(
                    f"eBible USFM changed (sha256 {sha}); review the source "
                    f"and update USFM_SHA256 in this script")
            build(zip_path, Path(args.core), Path(args.out))
        return
    sha = hashlib.sha256(zip_path.read_bytes()).hexdigest()
    if sha != USFM_SHA256:
        print(f"warning: USFM sha256 is {sha}, expected {USFM_SHA256}")
    build(zip_path, Path(args.core), Path(args.out))


if __name__ == "__main__":
    sys.exit(main())
