import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_blessed_bible/services/audio_bible_service.dart';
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

/// Answers chapter requests and honours `Range: bytes=N-` with a 206, so a
/// test can check that a resume asks only for the missing tail.
class _RangeServer extends http.BaseClient {
  _RangeServer(this.body);

  final List<int> body;
  final List<http.BaseRequest> requests = [];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    final range = request.headers['Range'];
    final match =
        range == null ? null : RegExp(r'^bytes=(\d+)-$').firstMatch(range);
    if (match != null) {
      final start = int.parse(match.group(1)!);
      final slice = body.sublist(start);
      return http.StreamedResponse(
        Stream<List<int>>.fromIterable([slice]),
        HttpStatus.partialContent,
        contentLength: slice.length,
        headers: {
          'content-range': 'bytes $start-${body.length - 1}/${body.length}',
        },
      );
    }
    return http.StreamedResponse(
      Stream<List<int>>.fromIterable([body]),
      HttpStatus.ok,
      contentLength: body.length,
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

  group('download controls', () {
    const gen1 = '/content/mp3/WEBD/01_Gen/01_Genesis_01.mp3';

    test('a chapter download can be paused, resumed and cancelled', () async {
      final body = List<int>.filled(64 * 1024, 5);
      final server = _ChapterServer(heldPath: gen1, heldBody: body);
      final notifier =
          containerWith(client: server).read(audioBibleProvider.notifier);
      notifier.debugSetState(
        const AudioBibleState(book: 'Genesis', chapter: 1),
      );

      final first = notifier.downloadCurrent();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(notifier.state.downloadProgress, isNotNull);
      notifier.pauseCurrentDownload();
      server.release();
      await first;
      expect(notifier.state.downloadPaused, isTrue);
      expect(await cache.has('genesis:1'), isFalse,
          reason: 'a paused chapter must not be written as finished');

      // Resume starts a fresh request and completes it.
      final resumed = notifier.downloadCurrent();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      server.release();
      await resumed;
      expect(notifier.state.downloadPaused, isFalse);
      expect(notifier.state.downloadProgress, isNull);
      expect(await cache.has('genesis:1'), isTrue);

      // Cancel midway drops the progress and the partial file.
      await cache.clear();
      final second = notifier.downloadCurrent();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final cancel = notifier.cancelCurrentDownload();
      server.release();
      await cancel;
      await second;
      expect(notifier.state.downloadProgress, isNull);
      expect(notifier.state.downloadPaused, isFalse);
      expect(await cache.has('genesis:1'), isFalse);
      final target = await cache.fileFor('genesis:1');
      expect(await File('${target.path}.part').exists(), isFalse,
          reason: 'a cancelled chapter leaves no partial file behind');
    });

    test('a paused chapter resumes its tail with an HTTP Range request',
        () async {
      final body = List<int>.generate(64 * 1024, (i) => i % 251);
      final server = _RangeServer(body);
      final notifier =
          containerWith(client: server).read(audioBibleProvider.notifier);
      final target = await cache.fileFor('genesis:1');
      final partial = File('${target.path}.part');
      await partial.writeAsBytes(body.sublist(0, 32 * 1024));
      notifier.debugSetState(const AudioBibleState(
        book: 'Genesis',
        chapter: 1,
        downloadProgress: 0.5,
        downloadPaused: true,
      ));

      await notifier.downloadCurrent();

      expect(server.requests, hasLength(1),
          reason: 'a 206 resume needs only one request');
      expect(server.requests.single.headers['Range'], 'bytes=${32 * 1024}-');
      expect(notifier.state.downloadPaused, isFalse);
      expect(notifier.state.downloadProgress, isNull);
      expect(notifier.state.downloaded, isTrue);
      expect(await cache.has('genesis:1'), isTrue);
      final stored = await cache.fileFor('genesis:1');
      expect(await stored.readAsBytes(), body,
          reason: 'the resumed tail must follow the bytes already kept');
      expect(await partial.exists(), isFalse);
    });

    test('a book download can be paused, resumed and cancelled', () async {
      final body = List<int>.filled(64 * 1024, 5);
      final server = _ChapterServer(heldPath: gen1, heldBody: body);
      final notifier =
          containerWith(client: server).read(audioBibleProvider.notifier);
      notifier.debugSetState(
        const AudioBibleState(book: 'Genesis', chapter: 1),
      );

      final first = notifier.downloadBook();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(notifier.state.bookDownloading, isTrue);
      notifier.pauseBookDownload();
      server.release();
      await first;
      expect(notifier.state.bookDownloadPaused, isTrue);
      expect(notifier.state.bookDownloadDone, 0);
      expect(await cache.has('genesis:1'), isFalse);

      final resumed = notifier.downloadBook();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      server.release();
      await resumed;
      expect(notifier.state.bookDownloadPaused, isFalse);
      expect(notifier.state.bookDownloading, isFalse);
      expect(await cache.has('genesis:1'), isTrue);

      await cache.clear();
      final second = notifier.downloadBook();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      notifier.cancelBookDownload();
      server.release();
      await second;
      expect(notifier.state.bookDownloadPaused, isFalse);
      expect(notifier.state.bookDownloading, isFalse);
      expect(notifier.state.bookDownloadDone, isNull);
      expect(await cache.has('genesis:1'), isFalse);
    });
  });

  group('switching chapters', () {
    ProviderContainer containerWithPlayer(_FakeAudioPlayer player) {
      final container = ProviderContainer(overrides: [
        audioBibleProvider.overrideWith(
          () => _TestAudioNotifier(player: player, cache: cache),
        ),
      ]);
      addTearDown(container.dispose);
      return container;
    }

    test('a manual switch remembers the chapter it left, and resumes it',
        () async {
      final player = _FakeAudioPlayer();
      final container = containerWithPlayer(player);
      final notifier = container.read(audioBibleProvider.notifier);

      // Genesis 1 was playing at 0:42 when the listener picked Revelation 12.
      notifier.debugSetState(const AudioBibleState(
        book: 'Genesis',
        chapter: 1,
        playing: true,
        position: Duration(seconds: 42),
        duration: Duration(minutes: 4),
      ));
      await notifier.openChapter('Revelation', 12);

      var s = container.read(audioBibleProvider);
      expect(s.book, 'Revelation');
      expect(s.chapter, 12);
      expect(s.returnTo, const AudioChapterRef('Genesis', 1));
      expect(s.returnToPosition, const Duration(seconds: 42));

      // One tap brings Genesis 1 back, and Revelation 12 becomes the way back.
      await notifier.resumeReturnTo();
      s = container.read(audioBibleProvider);
      expect(s.book, 'Genesis');
      expect(s.chapter, 1);
      expect(s.returnTo, const AudioChapterRef('Revelation', 12));
    });

    test('moving on at the end of a chapter clears the way-back reminder',
        () async {
      final player = _FakeAudioPlayer();
      final container = containerWithPlayer(player);
      final notifier = container.read(audioBibleProvider.notifier);

      // Opening the chapter attaches the player listeners the test needs.
      await notifier.openChapter('Genesis', 1);
      notifier.debugSetState(container.read(audioBibleProvider).copyWith(
            returnTo: const AudioChapterRef('Exodus', 3),
            returnToPosition: const Duration(seconds: 10),
          ));
      player.emitState(PlayerState(true, ProcessingState.completed));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final s = container.read(audioBibleProvider);
      expect(s.book, 'Genesis');
      expect(s.chapter, 2);
      expect(s.returnTo, isNull);
      expect(s.returnToPosition, Duration.zero);
    });
  });

  group('plan passage audio queue', () {
    test(
        'openQueue advances across books, stops at end, and openChapter clears queue',
        () async {
      final player = _FakeAudioPlayer();
      final container = ProviderContainer(overrides: [
        audioBibleProvider.overrideWith(
          () => _TestAudioNotifier(
            player: player,
            cache: cache,
          ),
        ),
      ]);
      addTearDown(container.dispose);

      final notifier = container.read(audioBibleProvider.notifier);
      await notifier.openQueue(const [
        AudioChapterRef('Genesis', 1),
        AudioChapterRef('Genesis', 1), // adjacent repeat deduplicated
        AudioChapterRef('Matthew', 1),
        AudioChapterRef('Song of Songs', 1),
      ]);

      var s = container.read(audioBibleProvider);
      expect(s.hasQueue, isTrue);
      expect(s.queue, const [
        AudioChapterRef('Genesis', 1),
        AudioChapterRef('Matthew', 1),
        AudioChapterRef('Song of Solomon', 1),
      ]);
      expect(s.queueIndex, 0);
      expect(s.book, 'Genesis');
      expect(s.chapter, 1);

      // Simulate completion of Genesis 1 -> advances to Matthew 1.
      player.emitState(PlayerState(true, ProcessingState.completed));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      s = container.read(audioBibleProvider);
      expect(s.queueIndex, 1);
      expect(s.book, 'Matthew');
      expect(s.chapter, 1);

      // Manual next/previous stay inside the queue.
      await notifier.nextChapter();
      s = container.read(audioBibleProvider);
      expect(s.queueIndex, 2);
      expect(s.book, 'Song of Solomon');
      expect(s.chapter, 1);

      await notifier.previousChapter();
      s = container.read(audioBibleProvider);
      expect(s.queueIndex, 1);
      expect(s.book, 'Matthew');

      // Completion at final queued chapter stops playback instead of advancing canonically.
      await notifier.nextChapter();
      player.emitState(PlayerState(true, ProcessingState.completed));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      s = container.read(audioBibleProvider);
      expect(s.queueIndex, 2);
      expect(s.playing, isFalse);

      // Regular openChapter clears any active plan queue.
      await notifier.openChapter('John', 3);
      s = container.read(audioBibleProvider);
      expect(s.hasQueue, isFalse);
      expect(s.queue, isEmpty);
      expect(s.queueIndex, isNull);
      expect(s.book, 'John');
      expect(s.chapter, 3);
    });
  });
}

class _TestAudioNotifier extends AudioBibleNotifier {
  _TestAudioNotifier({
    required this.player,
    required AudioCacheService cache,
  }) : super(
          cacheOverride: cache,
          verseLoader: (_, __) async => _verses,
        );

  final _FakeAudioPlayer player;

  @override
  AudioPlayer createAudioPlayer() => player;
}

class _FakeAudioPlayer extends Fake implements AudioPlayer {
  final StreamController<PlayerState> _state =
      StreamController<PlayerState>.broadcast();
  final StreamController<Duration> _position =
      StreamController<Duration>.broadcast();
  final StreamController<Duration?> _duration =
      StreamController<Duration?>.broadcast();

  void emitState(PlayerState s) => _state.add(s);

  @override
  Stream<PlayerState> get playerStateStream => _state.stream;

  @override
  Stream<Duration> get positionStream => _position.stream;

  @override
  Stream<Duration?> get durationStream => _duration.stream;

  @override
  Future<Duration?> setAudioSource(
    AudioSource audioSource, {
    bool preload = true,
    int? initialIndex,
    Duration? initialPosition,
  }) async {
    _duration.add(const Duration(minutes: 2));
    return const Duration(minutes: 2);
  }

  @override
  Future<void> play() async {
    _state.add(PlayerState(true, ProcessingState.ready));
  }

  @override
  Future<void> pause() async {
    _state.add(PlayerState(false, ProcessingState.ready));
  }

  @override
  Future<void> stop() async {
    _state.add(PlayerState(false, ProcessingState.idle));
  }

  @override
  Future<void> seek(Duration? position, {int? index}) async {}

  @override
  Future<void> setSpeed(double speed) async {}

  @override
  Future<void> dispose() async {
    await _state.close();
    await _position.close();
    await _duration.close();
  }
}
