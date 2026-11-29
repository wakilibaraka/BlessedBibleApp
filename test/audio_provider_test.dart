import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_blessed_bible/services/audio_cache_service.dart';
import 'package:the_blessed_bible/services/audio_verse_timing.dart';
import 'package:the_blessed_bible/state/audio_bible_provider.dart';

const _verses = <AudioVerseText>[
  (number: 1, text: 'aaaa'),
  (number: 2, text: 'bbbb'),
  (number: 3, text: 'cccc'),
  (number: 4, text: 'dddd'),
];

/// Answers chapter requests locally. One chapter's body can be held open, so a
/// test decides when that download is allowed to finish.
class _ChapterServer extends http.BaseClient {
  _ChapterServer({this.heldPath, this.heldBody});

  final String? heldPath;
  final List<int>? heldBody;
  final List<Uri> requests = [];
  final List<Completer<void>> _gates = [];

  /// Lets every held chapter finish.
  void release() {
    for (final gate in _gates) {
      if (!gate.isCompleted) gate.complete();
    }
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request.url);
    if (request.url.path == heldPath) {
      final controller = StreamController<List<int>>();
      final gate = Completer<void>();
      _gates.add(gate);
      unawaited(gate.future.then((_) {
        controller.add(heldBody!);
        return controller.close();
      }));
      return http.StreamedResponse(
        controller.stream,
        HttpStatus.ok,
        contentLength: heldBody!.length,
      );
    }
    return http.StreamedResponse(
      Stream<List<int>>.empty(),
      HttpStatus.ok,
      contentLength: 0,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory temp;
  late AudioCacheService cache;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    temp = await Directory.systemTemp.createTemp('audio_provider_test');
    cache = AudioCacheService(temp, maxBytes: 8 * 1024 * 1024);
  });

  tearDown(() async {
    if (await temp.exists()) await temp.delete(recursive: true);
  });

  ProviderContainer containerWith({
    http.Client? client,
    Future<List<AudioVerseText>> Function(String book, int chapter)?
        verseLoader,
  }) {
    final container = ProviderContainer(overrides: [
      audioBibleProvider.overrideWith(
        () => AudioBibleNotifier(
          cacheOverride: cache,
          clientFactory: client == null ? null : () => client,
          verseLoader: verseLoader,
        ),
      ),
    ]);
    addTearDown(container.dispose);
    return container;
  }

  test('stop forgets the chapter, so the mini player can go away', () async {
    final notifier = containerWith().read(audioBibleProvider.notifier);
    notifier.debugSetState(AudioBibleState(
      book: 'Genesis',
      chapter: 1,
      position: const Duration(seconds: 40),
      duration: const Duration(minutes: 4),
      downloaded: true,
      currentVerse: 2,
      timeline: AudioVerseTiming.estimate(
        verses: _verses,
        duration: const Duration(minutes: 4),
      ),
    ));
    expect(notifier.state.isCurrentChapter, isTrue);

    await notifier.stop();

    expect(notifier.state.isCurrentChapter, isFalse,
        reason: 'isCurrentChapter is what keeps the mini player on screen');
    expect(notifier.state.book, isNull);
    expect(notifier.state.chapter, isNull);
    expect(notifier.state.position, Duration.zero);
    expect(notifier.state.duration, isNull);
    expect(notifier.state.timeline.isEmpty, isTrue);
    expect(notifier.state.currentVerse, isNull);
    expect(notifier.state.downloaded, isFalse);
  });

  test('a chapter opened during another load still gets its timeline',
      () async {
    // Genesis 1's verses are still being read when the listener moves on.
    final slow = Completer<List<AudioVerseText>>();
    final notifier = containerWith(
      verseLoader: (book, chapter) =>
          chapter == 1 ? slow.future : Future.value(_verses),
    ).read(audioBibleProvider.notifier);

    final first = notifier.debugLoadTimeline('Genesis', 1);
    notifier.debugSetState(const AudioBibleState(
      book: 'Genesis',
      chapter: 2,
      duration: Duration(minutes: 4),
    ));
    await notifier.debugLoadTimeline('Genesis', 2);

    expect(notifier.state.timeline.spans, hasLength(4),
        reason: 'the second chapter must not be dropped while the first loads');
    expect([for (final span in notifier.state.timeline.spans) span.verse],
        [1, 2, 3, 4]);

    // The late first load must leave chapter 2 alone.
    slow.complete(_verses);
    await first;
    expect([for (final span in notifier.state.timeline.spans) span.verse],
        [1, 2, 3, 4]);
  });

  test('a book download never opens a second writer for a chapter in flight',
      () async {
    final body = List<int>.filled(64 * 1024, 7);
    final server = _ChapterServer(
      heldPath: '/content/mp3/WEBD/01_Gen/01_Genesis_01.mp3',
      heldBody: body,
    );
    final notifier =
        containerWith(client: server).read(audioBibleProvider.notifier);
    notifier.debugSetState(
      const AudioBibleState(book: 'Genesis', chapter: 1),
    );

    final single = notifier.downloadCurrent();
    // Let the single-chapter request reach the server and be held there.
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(server.requests, hasLength(1));

    // The book download runs to the end while chapter 1 is still in flight.
    await notifier.downloadBook();
    expect(
      server.requests.where((uri) => uri.path.endsWith('/01_Genesis_01.mp3')),
      hasLength(1),
      reason: 'two writers on one chapter would interleave the same .part file',
    );

    server.release();
    await single;

    expect(await cache.has('genesis:1'), isTrue);
    final stored = await cache.fileFor('genesis:1');
    expect(await stored.length(), body.length);
  });
}
