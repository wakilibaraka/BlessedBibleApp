import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:the_blessed_bible/utils/isolate_parsers.dart';

Map<String, dynamic> _entry(String id, String text,
        {String source = 'Volume'}) =>
    {
      'id': id,
      'author': 'A',
      'source': source,
      'scope': {'type': 'chapter', 'book': 'Revelation', 'chapter': 10},
      'text': text,
    };

void main() {
  test('identical scope + source + text is kept once', () {
    const text = 'The Proclamation of the Advent';
    final parsed = parseCommentaryJson(jsonEncode({
      'entries': [
        _entry('a', text),
        _entry('b', text),
        _entry('c', text),
        _entry('d', 'A different study of the same chapter.'),
      ],
    }));

    expect(parsed, hasLength(2));
    expect(parsed.first.id, 'a');
  });

  test('the same words under a different volume are both kept', () {
    const text = 'A shared quotation between two authors.';
    final parsed = parseCommentaryJson(jsonEncode({
      'entries': [
        _entry('a', text, source: 'Volume A'),
        _entry('b', text, source: 'Volume B'),
      ],
    }));

    expect(parsed, hasLength(2));
  });
}
