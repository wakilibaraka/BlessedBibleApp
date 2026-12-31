// Opening the player for a chapter other than the one playing must preview
// it: the current chapter keeps playing and only Play switches.

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_blessed_bible/data/local_storage/preferences_service.dart';
import 'package:the_blessed_bible/l10n/l10n.dart';
import 'package:the_blessed_bible/services/audio_bible_service.dart';
import 'package:the_blessed_bible/services/audio_cache_service.dart';
import 'package:the_blessed_bible/state/audio_bible_provider.dart';
import 'package:the_blessed_bible/theme/app_theme.dart';
import 'package:the_blessed_bible/ui/widgets/audio_bible_sheet.dart';

void main() {
  late Directory temp;
  late AudioCacheService cache;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    temp = await Directory.systemTemp.createTemp('audio_sheet_test');
    cache = AudioCacheService(temp, maxBytes: 8 * 1024 * 1024);
  });

  tearDown(() async {
    if (await temp.exists()) await temp.delete(recursive: true);
  });

  testWidgets('a different chapter previews and Play switches to it',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final player = _FakeAudioPlayer();
    final container = ProviderContainer(overrides: [
      preferencesProvider.overrideWithValue(PreferencesService(prefs)),
      audioBibleProvider.overrideWith(
        () => _TestAudioNotifier(player: player, cache: cache),
      ),
    ]);
    addTearDown(container.dispose);

    // Genesis 1 is playing when the listener opens Revelation 12's player.
    final notifier = container.read(audioBibleProvider.notifier);
    notifier.debugSetState(const AudioBibleState(
      book: 'Genesis',
      chapter: 1,
      playing: true,
      position: Duration(seconds: 42),
      duration: Duration(minutes: 4),
    ));

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.darkTheme(1.0),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: AudioBibleSheet(book: 'Revelation', chapter: 12),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 100));

    // The preview shows the wanted chapter and the one still playing.
    expect(find.text('Revelation 12'), findsOneWidget);
    expect(find.text('Play Revelation 12'), findsOneWidget);
    expect(find.text('Genesis 1'), findsOneWidget);
    var state = container.read(audioBibleProvider);
    expect(state.book, 'Genesis', reason: 'opening must not cut off audio');
    expect(state.playing, isTrue);

    await tester.tap(find.text('Play Revelation 12'));
    // Loading the chapter reads the cache file on disk, which needs real I/O.
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    state = container.read(audioBibleProvider);
    expect(state.book, 'Revelation');
    expect(state.chapter, 12);
    expect(state.returnTo, const AudioChapterRef('Genesis', 1));
    expect(state.returnToPosition, const Duration(seconds: 42));

    // The player now shows the way back to Genesis 1.
    expect(find.text('Back to Genesis 1 · 0:42'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });
}

class _TestAudioNotifier extends AudioBibleNotifier {
  _TestAudioNotifier({
    required this.player,
    required AudioCacheService cache,
  }) : super(
          cacheOverride: cache,
          verseLoader: (_, __) async => const [],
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
