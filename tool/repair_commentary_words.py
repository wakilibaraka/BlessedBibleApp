#!/usr/bin/env python3
"""Apply reviewed word and citation repairs without reformatting the pack."""
import argparse
import json
from pathlib import Path

PACK = Path('assets/commentary/commentary.json')
# Use the surrounding printed text to identify the passage; do not infer
# a Bible book from the entry's filing location.
FIXES = {
    'c_da_0089988b': ('glory that should follow." Peter 1:11', 'glory that should follow." 1 Peter 1:11'),
    'c_th_c7cc4de4': ('because the Father is with Me."1 JJohn 16:32.', 'because the Father is with Me." John 16:32.'),
    'c_th_98792880': ('Christ had 1John 2:19, 21. 706 said', 'Christ had John 2:19, 21. 706 said'),
    'c_pa_6f80645b': ('perdition.” Timothy 6:9.', 'perdition.” 1 Timothy 6:9.'),
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--write', action='store_true')
    args = parser.parse_args()
    raw = PACK.read_text(encoding='utf-8')
    entries = {e['id']: e['text'] for e in json.loads(raw)['entries']}
    for key, (old, new) in FIXES.items():
        if new in entries[key]:
            continue
        if entries[key].count(old) != 1:
            raise SystemExit(f'Unexpected text for {key}')
        for ascii_only in (False, True):
            before = json.dumps(old, ensure_ascii=ascii_only)[1:-1]
            after = json.dumps(new, ensure_ascii=ascii_only)[1:-1]
            if raw.count(before) == 1:
                raw = raw.replace(before, after, 1)
                break
        else:
            raise SystemExit(f'Cannot locate unique raw text for {key}')
        print(f'{key}: {old} -> {new}')
    if args.write:
        PACK.write_text(raw, encoding='utf-8')
    elif any(new not in entries[key] for key, (_, new) in FIXES.items()):
        raise SystemExit('Run with --write to apply the reviewed repairs')


if __name__ == '__main__':
    main()
