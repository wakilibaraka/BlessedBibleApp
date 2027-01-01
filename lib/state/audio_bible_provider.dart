import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/audio_anchor_store.dart';
import '../services/audio_bible_service.dart';
import '../services/audio_cache_service.dart';
import '../services/audio_verse_timing.dart';
import '../services/bible_database_service.dart';
import '../services/translation_pack_store.dart';
import 'bible_provider.dart';
import 'last_played_audio_provider.dart';

const Object _unset = Object();

/// Why playback stopped, in terms the UI can localize.
enum AudioFailure { unavailable, network }

class AudioBibleState {
  const AudioBibleState({
    this.book,
    this.chapter,
    this.playing = false,
    this.buffering = false,
    this.position = Duration.zero,
    this.duration,
    this.speed = 1.0,
    this.downloadProgress,
    this.downloadPaused = false,
    this.downloaded = false,
    this.cacheBytes = 0,
    this.failure,
    this.timeline = AudioVerseTimeline.empty,
    this.currentVerse,
    this.followAudio = true,
    this.advanceMode = AudioAdvanceMode.chapter,
    this.sleepRemaining,
    this.bookDownloadDone,
    this.bookDownloadTotal,
    this.bookDownloadPaused = false,
    this.queue = const [],
    this.queueIndex,
    this.returnTo,
    this.returnToPosition = Duration.zero,
  });

  final String? book;
  final int? chapter;
  final bool playing;
  final bool buffering;
  final Duration position;
  final Duration? duration;
  final double speed;

  /// 0..1 while a chapter is downloading, null when idle.
  final double? downloadProgress;

  /// True while a chapter download is paused mid-way.
  final bool downloadPaused;

  /// Whether the current chapter is on disk and can play offline.
  final bool downloaded;
  final int cacheBytes;
  final AudioFailure? failure;

  /// Where each verse sits in this chapter's narration. Empty until the
  /// chapter's text and duration are both known.
  final AudioVerseTimeline timeline;

  /// The verse being narrated right now, from [timeline].
  final int? currentVerse;

  /// Whether the reader scrolls to follow the narration.
  final bool followAudio;

  /// What happens at the end of a chapter.
  final AudioAdvanceMode advanceMode;

  /// Time left on the sleep timer, null when it is off.
  final Duration? sleepRemaining;

  /// Progress of a whole-book download: chapters finished / total.
  final int? bookDownloadDone;
  final int? bookDownloadTotal;
  final bool bookDownloadPaused;

  /// Transient plan-day playback queue; empty for normal chapter listening.
  final List<AudioChapterRef> queue;
  final int? queueIndex;

  /// The chapter and position that were playing just before a manual switch,
  /// so the player can offer a one-tap way back.
  final AudioChapterRef? returnTo;
  final Duration returnToPosition;

  bool get isCurrentChapter => book != null && chapter != null;

  bool get hasQueue => queue.isNotEmpty && queueIndex != null;

  bool get sleepTimerActive => sleepRemaining != null;

  bool get bookDownloading =>
      bookDownloadDone != null && bookDownloadTotal != null;

  AudioBibleState copyWith({
    Object? book = _unset,
    Object? chapter = _unset,
    bool? playing,
    bool? buffering,
    Duration? position,
    Object? duration = _unset,
    double? speed,
    Object? downloadProgress = _unset,
    bool? downloadPaused,
    bool? downloaded,
    int? cacheBytes,
    Object? failure = _unset,
    AudioVerseTimeline? timeline,
    Object? currentVerse = _unset,
    bool? followAudio,
    AudioAdvanceMode? advanceMode,
    Object? sleepRemaining = _unset,
    Object? bookDownloadDone = _unset,
    Object? bookDownloadTotal = _unset,
    bool? bookDownloadPaused,
    List<AudioChapterRef>? queue,
    Object? queueIndex = _unset,
    Object? returnTo = _unset,
    Duration? returnToPosition,
  }) {
    return AudioBibleState(
      book: identical(book, _unset) ? this.book : book as String?,
      chapter: identical(chapter, _unset) ? this.chapter : chapter as int?,
      playing: playing ?? this.playing,
      buffering: buffering ?? this.buffering,
      position: position ?? this.position,
      duration:
          identical(duration, _unset) ? this.duration : duration as Duration?,
      speed: speed ?? this.speed,
      downloadProgress: identical(downloadProgress, _unset)
          ? this.downloadProgress
          : downloadProgress as double?,
      downloadPaused: downloadPaused ?? this.downloadPaused,
      downloaded: downloaded ?? this.downloaded,
      cacheBytes: cacheBytes ?? this.cacheBytes,
      failure:
          identical(failure, _unset) ? this.failure : failure as AudioFailure?,
      timeline: timeline ?? this.timeline,
      currentVerse: identical(currentVerse, _unset)
          ? this.currentVerse
          : currentVerse as int?,
      followAudio: followAudio ?? this.followAudio,
      advanceMode: advanceMode ?? this.advanceMode,
      sleepRemaining: identical(sleepRemaining, _unset)
          ? this.sleepRemaining
          : sleepRemaining as Duration?,
      bookDownloadDone: identical(bookDownloadDone, _unset)
          ? this.bookDownloadDone
          : bookDownloadDone as int?,
      bookDownloadTotal: identical(bookDownloadTotal, _unset)
          ? this.bookDownloadTotal
          : bookDownloadTotal as int?,
      bookDownloadPaused: bookDownloadPaused ?? this.bookDownloadPaused,
      queue: queue ?? this.queue,
      queueIndex:
          identical(queueIndex, _unset) ? this.queueIndex : queueIndex as int?,
      returnTo: identical(returnTo, _unset)
          ? this.returnTo
          : returnTo as AudioChapterRef?,
      returnToPosition: returnToPosition ?? this.returnToPosition,
    );
  }
}

/// Thrown inside a download stream when the listener pauses or cancels it.
class _DownloadStopped implements Exception {
  const _DownloadStopped();
}

/// One player for the whole app, so a chapter keeps playing while the reader
/// scrolls or the sheet is dismissed.
class AudioBibleNotifier extends Notifier<AudioBibleState> {
  AudioBibleNotifier({
    this.cacheOverride,
    this.clientFactory,
    this.verseLoader,
  });

  /// Test seams. The platform player, the network and the verse source are
  /// the three things a unit test cannot provide; production leaves them all
  /// null and the real ones are used.
  final AudioCacheService? cacheOverride;
  final http.Client Function()? clientFactory;
  final Future<List<AudioVerseText>> Function(String book, int chapter)?
      verseLoader;

  static const _followKey = 'audio_follow_audio';
  static const _advanceKey = 'audio_advance_mode';

  AudioPlayer? _player;
  StreamSubscription<PlayerState>? _playerSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration?>? _durationSub;
  AudioCacheService? _cache;
  Timer? _sleepTicker;

  /// Set while a chapter load started by auto-advance or the next/previous
  /// buttons is in flight, so a second trigger is dropped instead of opening
  /// two chapters at once.
  bool _navigating = false;

  /// Monotonic guard so a slow earlier [openChapter] call cannot clobber
  /// a newer chapter selection.
  int _loadToken = 0;

  /// The chapter id whose completion event has already been acted on. The
  /// player can report `completed` more than once for the same source.
  String? _consumedCompletion;

  /// Verses of the chapter the timeline was last built from, and the timeline
  /// it produced, so a duration that arrives late can be applied without a
  /// second database read.
  String? _timelineChapterId;
  List<AudioVerseText> _timelineVerses = const [];
  Duration? _timelineDuration;

  /// The chapter whose timeline is being read right now. A load for a
  /// different chapter still starts: opening the next chapter while the
  /// previous one's verses were still being read used to drop the new load
  /// and leave that chapter without read-along until it was reopened.
  String? _timelineLoadingFor;

  /// The chapter id the player really holds. Playback after a failed load
  /// must not fall back to whatever was loaded before.
  String? _loadedChapterId;

  /// Corrections the listener made by tapping the verse they can hear, kept
  /// per chapter so scrubbing back to it keeps the correction.
  final Map<String, VerseAnchor> _anchors = {};

  /// Persists those corrections, so a chapter only has to be corrected once.
  static const AudioAnchorStore _anchorStore = AudioAnchorStore();
  Future<void>? _anchorsLoading;

  /// Bumped to stop an in-flight chapter or book download (pause or cancel).
  int _chapterDownloadToken = 0;
  int _bookDownloadToken = 0;

  /// In-flight chapter transfers and their HTTP clients, so pause/cancel can
  /// close the request and a resume can wait for the old writer to unwind.
  final Map<String, Completer<void>> _chapterDownloaders = {};
  final Map<String, http.Client> _chapterDownloadClients = {};
  Completer<void>? _bookDownloader;
  http.Client? _bookDownloadClient;

  /// A verse to jump to once the timeline for a freshly opened chapter is
  /// ready (used by "play from this verse").
  int? _pendingStartVerse;

  /// Last position written to the resume point, so the position stream does
  /// not rewrite preferences several times a second.
  Duration _lastRecordedPosition = Duration.zero;

  @override
  AudioBibleState build() {
    _loadPreferences();
    unawaited(_ensureAnchorsLoaded());
    ref.onDispose(() {
      _loadToken++;
      _playerSub?.cancel();
      _positionSub?.cancel();
      _durationSub?.cancel();
      _sleepTicker?.cancel();
      _player?.dispose();
    });
    return const AudioBibleState();
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final follow = prefs.getBool(_followKey);
      final modeName = prefs.getString(_advanceKey);
      final mode = modeName == null
          ? AudioAdvanceMode.chapter
          : AudioAdvanceMode.values.firstWhere(
              (m) => m.name == modeName,
              orElse: () => AudioAdvanceMode.chapter,
            );
      state = state.copyWith(
        followAudio: follow ?? state.followAudio,
        advanceMode: mode,
      );
    } catch (_) {
      // Preferences are a convenience; the defaults are usable.
    }
  }

  AudioPlayer get _audio => _player ??= _createPlayer();

  @visibleForTesting
  AudioPlayer createAudioPlayer() => AudioPlayer();

  @visibleForTesting
  Future<AudioCacheService> openAudioCache() => AudioCacheService.openDefault();

  AudioPlayer _createPlayer() {
    final player = createAudioPlayer();
    _playerSub = player.playerStateStream.listen((playerState) {
      final processing = playerState.processingState;
      state = state.copyWith(
        playing: playerState.playing && processing != ProcessingState.completed,
        buffering: processing == ProcessingState.loading ||
            processing == ProcessingState.buffering,
      );
      if (processing == ProcessingState.completed) {
        final completedBook = state.book;
        final completedChapter = state.chapter;
        if (state.hasQueue) {
          final id = (completedBook != null && completedChapter != null)
              ? AudioBibleService.chapterId(completedBook, completedChapter)
              : null;
          final nextIndex = state.queueIndex! + 1;
          if (state.advanceMode != AudioAdvanceMode.off &&
              !_navigating &&
              id != null &&
              _consumedCompletion != id &&
              nextIndex < state.queue.length) {
            _consumedCompletion = id;
            unawaited(_navigateQueue(nextIndex));
          } else if (!_navigating) {
            state = state.copyWith(playing: false);
            _clearSleepTimer();
          }
          return;
        }
        final target = AudioBibleService.advanceAfterCompletion(
          book: completedBook,
          chapter: completedChapter,
          consumedFor: _consumedCompletion,
          navigating: _navigating,
          mode: state.advanceMode,
        );
        if (target != null) {
          _consumedCompletion =
              AudioBibleService.chapterId(completedBook!, completedChapter!);
          // Continuous listening: move to the next chapter instead of
          // silently stopping at the end of a chapter.
          unawaited(_navigate(target));
        } else if (!_navigating) {
          state = state.copyWith(playing: false);
          _clearSleepTimer();
        }
      }
    });
    _positionSub = player.positionStream.listen((position) {
      final verse = state.timeline.verseAt(position);
      state = state.copyWith(
        position: position,
        currentVerse: verse ?? state.currentVerse,
      );
      // Keep a resumable point current without writing preferences on every
      // tick; ten seconds is finer than anyone resumes to.
      if (state.isCurrentChapter &&
          (position - _lastRecordedPosition).abs() >=
              const Duration(seconds: 10)) {
        _lastRecordedPosition = position;
        _recordLastPlayed(state.book!, state.chapter!, position);
      }
    });
    _durationSub = player.durationStream.listen((duration) {
      if (duration == null) return;
      state = state.copyWith(duration: duration);
      // The first duration is what makes a timeline possible; a later change
      // means the old one was an estimate and has to be redrawn.
      if (_timelineDuration != duration) {
        _applyTimeline();
      }
    });
    return player;
  }

  Future<AudioCacheService> _ensureCache() async {
    final existing = _cache;
    if (existing != null) return existing;
    // One definition of where chapters live, shared with Settings → Storage.
    final cache = cacheOverride ?? await openAudioCache();
    _cache = cache;
    return cache;
  }

  http.Client _newClient() => (clientFactory ?? http.Client.new)();

  /// Chapters the player is holding, which the cache must not evict.
  Set<String> get _playingChapterIds => state.isCurrentChapter
      ? {AudioBibleService.chapterId(state.book!, state.chapter!)}
      : const {};

  /// Remembers the chapter and position for Home's Continue listening card.
  void _recordLastPlayed(String book, int chapter, Duration position) {
    unawaited(ref.read(lastPlayedAudioProvider.notifier).record(
          book: book,
          chapter: chapter,
          position: position,
        ));
  }

  Future<void> _refreshCacheInfo() async {
    final cache = await _ensureCache();
    final id = state.isCurrentChapter
        ? AudioBibleService.chapterId(state.book!, state.chapter!)
        : null;
    final bytes = await cache.totalBytes();
    final downloaded = id == null ? false : await cache.has(id);
    state = state.copyWith(
      cacheBytes: bytes,
      downloaded: downloaded,
      downloadProgress: null,
    );
  }

  /// The chapter's verses in the translation that is actually narrated, so
  /// verse weights match the audio. Falls back to the backbone when the WEB
  /// pack cannot be opened for any reason.
  Future<List<AudioVerseText>> _versesForTiming(
      String book, int chapter) async {
    final loader = verseLoader;
    if (loader != null) return loader(book, chapter);
    final books = ref.read(bibleProvider).books;
    // Compared in the app's spelling: the recording calls the app's "Song of
    // Solomon" "Song of Songs", and a plain string compare finds no book and
    // silently switches read-along off for it.
    final wanted = AudioBibleService.appBookName(book).toLowerCase();
    final index = books.indexWhere((b) =>
        AudioBibleService.appBookName(b.name).toLowerCase() == wanted ||
        b.abbreviation.toLowerCase() == book.trim().toLowerCase());
    if (index < 0) return const [];
    final bookNumber = index + 1;

    for (final id in const [
      TranslationPackStore.audioTranslationId,
      'kjv',
    ]) {
      try {
        if (id != 'kjv') await bibleDbService.ensureTranslationReady(id);
        final verses = await bibleDbService.getChapter(id, bookNumber, chapter);
        if (verses.isNotEmpty) {
          return [
            for (final verse in verses)
              (number: verse.number, text: verse.text),
          ];
        }
      } catch (_) {
        // Try the next source; read-along is a bonus, not a precondition.
      }
    }
    return const [];
  }

  /// Loads saved corrections once; every chapter opened afterwards gets its
  /// correction applied by [_applyTimeline] without another disk read.
  Future<void> _ensureAnchorsLoaded() {
    return _anchorsLoading ??= _loadAnchors();
  }

  Future<void> _loadAnchors() async {
    try {
      final saved = await _anchorStore.load();
      _anchors.addAll(saved);
    } catch (_) {
      // Read-along still works without corrections; it is just an estimate.
    }
  }

  Future<void> _persistAnchor(AudioSyncAnchor anchor) async {
    try {
      await _anchorStore.save(anchor);
    } catch (_) {
      // A correction that cannot be written still applies to this session.
    }
  }

  Future<void> _loadTimeline(String book, int chapter) async {
    final id = AudioBibleService.chapterId(book, chapter);
    // Only this chapter is already loading; another one is a different load
    // that must not be dropped on the floor.
    if (_timelineLoadingFor == id) return;
    _timelineLoadingFor = id;
    try {
      final verses = await _versesForTiming(book, chapter);
      if (!ref.mounted || verses.isEmpty) return;
      if (state.book != book || state.chapter != chapter) return;
      // A saved correction has to be in place before the first timeline is
      // built, otherwise the chapter opens uncorrected and then jumps.
      await _ensureAnchorsLoaded();
      if (!ref.mounted || state.book != book || state.chapter != chapter) {
        return;
      }
      _timelineChapterId = id;
      _timelineVerses = verses;
      _applyTimeline();
    } finally {
      if (_timelineLoadingFor == id) _timelineLoadingFor = null;
    }
  }

  /// Builds (or rebuilds) the verse timeline from the cached verses and the
  /// duration the player reported, applying the listener's anchor for this
  /// chapter if there is one.
  void _applyTimeline() {
    final duration = state.duration;
    final id = _timelineChapterId;
    if (id == null || _timelineVerses.isEmpty) return;
    if (duration == null || duration <= Duration.zero) return;
    if (_timelineDuration == duration && !state.timeline.isEmpty) return;

    final timeline = AudioVerseTiming.estimate(
      verses: _timelineVerses,
      duration: duration,
      anchor: _anchors[id],
    );
    _timelineDuration = duration;
    state = state.copyWith(
      timeline: timeline,
      currentVerse: timeline.verseAt(state.position),
    );

    // A chapter opened with "play from this verse" waits for the timeline
    // before it can seek, because verse starts are derived from the duration.
    final pending = _pendingStartVerse;
    if (pending != null) {
      _pendingStartVerse = null;
      final span = timeline.spanOf(pending);
      if (span != null) unawaited(seek(span.start));
    }
  }

  /// Plays a chapter from a specific verse, loading it first when needed.
  Future<void> playFromVerse(String book, int chapter, int verse) async {
    if (state.book == book && state.chapter == chapter) {
      if (!state.timeline.isEmpty) {
        await seekToVerse(verse);
        if (!state.playing) await toggle();
        return;
      }
      _pendingStartVerse = verse;
      _applyTimeline();
      if (!state.playing) await toggle();
      return;
    }
    await openChapter(book, chapter, startAtVerse: verse);
  }

  /// Starts playing an ordered chapter queue (e.g. a multi-passage reading
  /// plan day), normalizing book spellings and deduplicating adjacent repeats.
  Future<void> openQueue(
    List<AudioChapterRef> chapters, {
    int startIndex = 0,
    bool autoplay = true,
  }) async {
    final normalized = <AudioChapterRef>[];
    for (final c in chapters) {
      final ref = AudioChapterRef(
        AudioBibleService.appBookName(c.bookName),
        c.chapter,
      );
      if (normalized.isNotEmpty && normalized.last == ref) continue;
      normalized.add(ref);
    }
    if (normalized.isEmpty) return;
    final idx = startIndex.clamp(0, normalized.length - 1);
    final target = normalized[idx];
    state = state.copyWith(queue: normalized, queueIndex: idx);
    await _openChapterInternal(
      target.bookName,
      target.chapter,
      autoplay: autoplay,
      keepQueue: true,
      returnTo: null,
    );
  }

  /// Loads a chapter and (by default) starts it. A downloaded chapter plays
  /// from disk, everything else streams — that is what keeps storage small.
  /// Clears any active plan-day queue so regular listening advances normally.
  Future<void> openChapter(
    String book,
    int chapter, {
    bool autoplay = true,
    int? startAtVerse,
    Duration? startAt,
  }) {
    // A manual switch remembers what was playing so the player can offer a
    // one-tap way back. Reopening the same chapter keeps the old reminder.
    final target = AudioBibleService.appBookName(book);
    final switching = state.isCurrentChapter &&
        !(AudioBibleService.appBookName(state.book!) == target &&
            state.chapter == chapter);
    return _openChapterInternal(
      book,
      chapter,
      autoplay: autoplay,
      startAtVerse: startAtVerse,
      startAt: startAt,
      keepQueue: false,
      returnTo: switching
          ? AudioChapterRef(state.book!, state.chapter!)
          : state.returnTo,
      returnToPosition: switching ? state.position : state.returnToPosition,
    );
  }

  /// Returns to the chapter that was left by the last manual switch.
  Future<void> resumeReturnTo() async {
    final target = state.returnTo;
    if (target == null) return;
    await openChapter(
      target.bookName,
      target.chapter,
      startAt: state.returnToPosition,
    );
  }

  Future<void> _openChapterInternal(
    String book,
    int chapter, {
    bool autoplay = true,
    int? startAtVerse,
    Duration? startAt,
    required bool keepQueue,
    AudioChapterRef? returnTo,
    Duration returnToPosition = Duration.zero,
  }) async {
    final token = ++_loadToken;
    // One spelling everywhere: a chapter opened by the recording's name is the
    // same chapter, cache file and reader page as one opened by the app's.
    final bookName = AudioBibleService.appBookName(book);
    _pendingStartVerse = startAtVerse;
    final url = AudioBibleService.urlFor(bookName, chapter);
    if (url == null) {
      state = state.copyWith(
        book: bookName,
        chapter: chapter,
        playing: false,
        buffering: false,
        position: Duration.zero,
        duration: null,
        failure: AudioFailure.unavailable,
        timeline: AudioVerseTimeline.empty,
        currentVerse: null,
        queue: keepQueue ? null : const [],
        queueIndex: keepQueue ? _unset : null,
        returnTo: returnTo,
        returnToPosition: returnToPosition,
      );
      return;
    }

    // A new load is a new completion budget: replaying this chapter later
    // must be allowed to advance again.
    _consumedCompletion = null;
    _timelineChapterId = null;
    _timelineVerses = const [];
    _timelineDuration = null;
    _loadedChapterId = null;
    state = state.copyWith(
      book: bookName,
      chapter: chapter,
      playing: false,
      buffering: true,
      position: Duration.zero,
      duration: null,
      failure: null,
      timeline: AudioVerseTimeline.empty,
      currentVerse: null,
      queue: keepQueue ? null : const [],
      queueIndex: keepQueue ? _unset : null,
      returnTo: returnTo,
      returnToPosition: returnToPosition,
    );

    final cache = await _ensureCache();
    if (!ref.mounted || token != _loadToken) return;
    final id = AudioBibleService.chapterId(bookName, chapter);
    final file = await cache.fileFor(id);
    if (!ref.mounted || token != _loadToken) return;
    try {
      final player = _audio;
      // The media item is what the lock screen and notification show.
      final mediaItem = MediaItem(
        id: id,
        title: '$bookName $chapter',
        album: 'World English Bible',
        artist: 'Read by David Williams',
      );
      final exists = await file.exists();
      if (!ref.mounted || token != _loadToken) return;
      if (exists) {
        await player.setAudioSource(
          AudioSource.file(file.path, tag: mediaItem),
        );
      } else {
        await player.setAudioSource(
          AudioSource.uri(Uri.parse(url), tag: mediaItem),
        );
      }
      if (!ref.mounted || token != _loadToken) return;
      _loadedChapterId = id;
      // Resuming from Home lands where the listener left off.
      if (startAt != null && startAt > Duration.zero) {
        await player.seek(startAt);
        if (!ref.mounted || token != _loadToken) return;
        _lastRecordedPosition = startAt;
      }
      if (autoplay) await player.play();
      if (!ref.mounted || token != _loadToken) return;
      state = state.copyWith(downloaded: exists);
    } catch (_) {
      if (!ref.mounted || token != _loadToken) return;
      _loadedChapterId = null;
      state = state.copyWith(
        buffering: false,
        playing: false,
        failure: AudioFailure.network,
      );
    }
    if (!ref.mounted || token != _loadToken) return;
    await _refreshCacheInfo();
    if (!ref.mounted || token != _loadToken) return;
    _recordLastPlayed(bookName, chapter, startAt ?? Duration.zero);
    // Read-along needs the text; it is fetched alongside playback so a slow
    // database never delays the sound.
    unawaited(_loadTimeline(bookName, chapter));
  }

  Future<void> toggle() async {
    if (!state.isCurrentChapter) return;
    final book = state.book!;
    final chapter = state.chapter!;
    // A chapter that never finished loading is not what the player holds, so
    // play would resume the previous chapter under this label. Load it again
    // instead, which is also what the listener is asking for.
    if (_loadedChapterId != AudioBibleService.chapterId(book, chapter)) {
      await openChapter(book, chapter);
      return;
    }
    final player = _audio;
    try {
      if (state.playing) {
        await player.pause();
        // Pausing is a natural resume point; write it immediately.
        _recordLastPlayed(book, chapter, state.position);
      } else {
        await player.play();
      }
    } catch (_) {
      // A player error must not escape an unawaited button callback.
      state = state.copyWith(
        playing: false,
        buffering: false,
        failure: AudioFailure.network,
      );
    }
  }

  Future<void> seek(Duration position) async {
    if (!state.isCurrentChapter) return;
    await _audio.seek(position);
  }

  Future<void> skip(Duration offset) async {
    if (!state.isCurrentChapter) return;
    final target = state.position + offset;
    final duration = state.duration;
    var clamped = target < Duration.zero ? Duration.zero : target;
    if (duration != null && clamped > duration) clamped = duration;
    await _audio.seek(clamped);
  }

  /// Jumps to where a verse starts, using the estimated timeline.
  Future<void> seekToVerse(int verse) async {
    final span = state.timeline.spanOf(verse);
    if (span == null) return;
    await seek(span.start);
  }

  /// Records that [verse] is what the listener hears at the current position
  /// and re-draws the rest of the chapter from there. This is how the
  /// estimated timeline is corrected when it drifts.
  Future<void> anchorHere(int verse) async {
    final book = state.book;
    final chapter = state.chapter;
    if (book == null || chapter == null) return;
    final id = AudioBibleService.chapterId(book, chapter);
    final anchor = VerseAnchor(verse: verse, at: state.position);
    _anchors[id] = anchor;
    unawaited(_persistAnchor(AudioSyncAnchor(
      book: book,
      chapter: chapter,
      verse: verse,
      position: anchor.at,
      savedAt: DateTime.now(),
    )));
    _timelineDuration = null;
    _applyTimeline();
  }

  Future<void> setSpeed(double speed) async {
    final clamped = speed.clamp(0.5, 2.0).toDouble();
    await _audio.setSpeed(clamped);
    state = state.copyWith(speed: clamped);
  }

  Future<void> cycleSpeed() =>
      setSpeed(AudioBibleService.nextSpeed(state.speed));

  /// Whether the reader scrolls with the narration.
  Future<void> setFollowAudio(bool value) async {
    state = state.copyWith(followAudio: value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_followKey, value);
    } catch (_) {}
  }

  Future<void> toggleFollowAudio() => setFollowAudio(!state.followAudio);

  Future<void> setAdvanceMode(AudioAdvanceMode mode) async {
    state = state.copyWith(advanceMode: mode);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_advanceKey, mode.name);
    } catch (_) {}
  }

  /// Single entry point for every advance, so auto-advance and the buttons
  /// cannot both start a load for the same tap.
  Future<void> _navigate(AudioChapterRef target) async {
    if (_navigating) return;
    _navigating = true;
    try {
      // Moving on by itself is not a manual switch: no way-back reminder.
      await _openChapterInternal(
        target.bookName,
        target.chapter,
        keepQueue: false,
        returnTo: null,
      );
    } finally {
      _navigating = false;
    }
  }

  Future<void> _navigateQueue(int index) async {
    if (_navigating || index < 0 || index >= state.queue.length) return;
    _navigating = true;
    try {
      final target = state.queue[index];
      state = state.copyWith(queueIndex: index);
      await _openChapterInternal(
        target.bookName,
        target.chapter,
        keepQueue: true,
        returnTo: null,
      );
    } finally {
      _navigating = false;
    }
  }

  Future<void> nextChapter() async {
    if (state.hasQueue) {
      final nextIdx = state.queueIndex! + 1;
      if (nextIdx < state.queue.length) await _navigateQueue(nextIdx);
      return;
    }
    final next = AudioBibleService.next(state.book ?? '', state.chapter ?? 0);
    if (next != null) await _navigate(next);
  }

  Future<void> previousChapter() async {
    if (state.hasQueue) {
      final prevIdx = state.queueIndex! - 1;
      if (prevIdx >= 0) await _navigateQueue(prevIdx);
      return;
    }
    final previous =
        AudioBibleService.previous(state.book ?? '', state.chapter ?? 0);
    if (previous != null) await _navigate(previous);
  }

  // ── Sleep timer ──────────────────────────────────────────────────

  static const List<Duration?> sleepOptions = [
    Duration(minutes: 15),
    Duration(minutes: 30),
    Duration(minutes: 45),
    Duration(minutes: 60),
    null,
  ];

  /// Steps through 15 / 30 / 45 / 60 minutes and then off.
  Future<void> cycleSleepTimer() async {
    final current = state.sleepRemaining;
    var next = sleepOptions.first;
    if (current != null) {
      // Snap to the closest option so a ticking timer still cycles cleanly.
      var best = sleepOptions.first;
      for (final option in sleepOptions) {
        if (option == null) continue;
        final bestDiff = (best! - current).abs();
        final optionDiff = (option - current).abs();
        if (optionDiff < bestDiff) best = option;
      }
      final index = sleepOptions.indexOf(best);
      next = sleepOptions[(index + 1) % sleepOptions.length];
    }
    await setSleepTimer(next);
  }

  Future<void> setSleepTimer(Duration? remaining) async {
    _sleepTicker?.cancel();
    _sleepTicker = null;
    if (remaining == null) {
      state = state.copyWith(sleepRemaining: null);
      return;
    }
    state = state.copyWith(sleepRemaining: remaining);
    _sleepTicker = Timer.periodic(const Duration(seconds: 1), (timer) {
      final left = state.sleepRemaining;
      if (left == null) {
        timer.cancel();
        return;
      }
      final next = left - const Duration(seconds: 1);
      if (next <= Duration.zero) {
        timer.cancel();
        _sleepTicker = null;
        state = state.copyWith(sleepRemaining: null);
        unawaited(_audio.pause());
      } else {
        state = state.copyWith(sleepRemaining: next);
      }
    });
  }

  void _clearSleepTimer() {
    _sleepTicker?.cancel();
    _sleepTicker = null;
    if (state.sleepRemaining != null) {
      state = state.copyWith(sleepRemaining: null);
    }
  }

  // ── Downloads ────────────────────────────────────────────────────

  /// Downloads the current chapter to the cache, keeping the on-disk total
  /// under the service's cap by dropping the oldest downloads first.
  ///
  /// Calling it again while paused resumes with an HTTP Range request from the
  /// bytes already in the `.part` file, so nothing is downloaded twice.
  Future<void> downloadCurrent() async {
    if (!state.isCurrentChapter) return;
    final resuming = state.downloadPaused;
    if (state.downloadProgress != null && !resuming) return;
    final book = state.book!;
    final chapter = state.chapter!;
    final url = AudioBibleService.urlFor(book, chapter);
    if (url == null) {
      state = state.copyWith(failure: AudioFailure.unavailable);
      return;
    }
    final id = AudioBibleService.chapterId(book, chapter);
    // A paused/cancelled transfer may still be closing; let it finish so two
    // writers never touch the same .part file.
    final closing = _chapterDownloaders[id];
    if (closing != null) {
      await closing.future;
      if (!state.isCurrentChapter) return;
      if (state.downloadProgress != null && !state.downloadPaused) return;
    }
    final cache = await _ensureCache();
    final token = ++_chapterDownloadToken;
    final done = Completer<void>();
    _chapterDownloaders[id] = done;
    // A leftover `.part` file is where the last transfer stopped, whether it
    // was paused or the OS killed it. Resume from there when possible.
    final target = await cache.fileFor(id);
    final partial = File('${target.path}.part');
    final offset = !await target.exists() && await partial.exists()
        ? await partial.length()
        : 0;
    // 0.0, not 0: copyWith casts to double? and an int literal throws there.
    state = state.copyWith(
      downloadProgress: resuming && offset > 0 ? state.downloadProgress : 0.0,
      downloadPaused: false,
      failure: null,
    );

    final client = _newClient();
    _chapterDownloadClients[id] = client;
    try {
      var response = await client.send(http.Request('GET', Uri.parse(url))
        ..headers.addAll(
          offset > 0 ? {'Range': 'bytes=$offset-'} : const {},
        ));
      if (response.statusCode == HttpStatus.requestedRangeNotSatisfiable &&
          offset > 0) {
        // The partial file was stale; start over once without a Range.
        await response.stream.drain<void>();
        await cache.deletePartial(id);
        response = await client.send(http.Request('GET', Uri.parse(url)));
      }
      int startOffset;
      int? totalBytes;
      if (response.statusCode == HttpStatus.partialContent) {
        final match = RegExp(r'^bytes (\d+)-(\d+)/(\d+|\*)$')
            .firstMatch(response.headers['content-range']?.trim() ?? '');
        if (match == null || int.parse(match.group(1)!) != offset) {
          throw HttpException('Unexpected Content-Range', uri: Uri.parse(url));
        }
        startOffset = offset;
        totalBytes = match.group(3) == '*' ? null : int.parse(match.group(3)!);
      } else if (response.statusCode == HttpStatus.ok) {
        // The server ignored Range (or none was sent): write from byte 0.
        startOffset = 0;
        totalBytes = response.contentLength;
      } else {
        throw HttpException('HTTP ${response.statusCode}', uri: Uri.parse(url));
      }
      // The cache enforces the cap itself, including when the server sends
      // no Content-Length, and never evicts the chapter that is playing.
      await cache.storeStream(
        id,
        response.stream,
        totalBytes: totalBytes,
        startOffset: startOffset,
        keepPartialOnError: true,
        protect: _playingChapterIds,
        onProgress: (received, total) {
          if (token != _chapterDownloadToken) {
            throw const _DownloadStopped();
          }
          if (total != null && total > 0) {
            state = state.copyWith(downloadProgress: received / total);
          }
        },
      );
    } on _DownloadStopped {
      // Paused: the `.part` file stays so the next resume can use Range.
      // Cancelled: [cancelCurrentDownload] has already bumped the token and
      // deletes the `.part` file itself. Leave the state to the control.
      return;
    } catch (_) {
      if (token == _chapterDownloadToken) {
        state = state.copyWith(
          downloadProgress: null,
          downloadPaused: false,
          failure: AudioFailure.network,
        );
      }
      return;
    } finally {
      client.close();
      if (identical(_chapterDownloadClients[id], client)) {
        _chapterDownloadClients.remove(id);
      }
      if (identical(_chapterDownloaders[id], done)) {
        _chapterDownloaders.remove(id);
      }
      if (!done.isCompleted) done.complete();
    }
    if (token == _chapterDownloadToken) await _refreshCacheInfo();
  }

  /// Pauses the chapter download mid-way; [downloadCurrent] resumes it.
  void pauseCurrentDownload() {
    if (state.downloadProgress == null || state.downloadPaused) return;
    _chapterDownloadToken++;
    final id = AudioBibleService.chapterId(state.book!, state.chapter!);
    _chapterDownloadClients.remove(id)?.close();
    state = state.copyWith(downloadPaused: true);
  }

  /// Stops the chapter download and drops its partial file.
  Future<void> cancelCurrentDownload() async {
    if (state.downloadProgress == null) return;
    _chapterDownloadToken++;
    final id = AudioBibleService.chapterId(state.book!, state.chapter!);
    _chapterDownloadClients.remove(id)?.close();
    state = state.copyWith(downloadProgress: null, downloadPaused: false);
    // Let the writer unwind before removing the `.part` file it was writing.
    final closing = _chapterDownloaders[id];
    if (closing != null) await closing.future;
    final cache = await _ensureCache();
    await cache.deletePartial(id);
  }

  /// Downloads every chapter of the current book for offline listening.
  ///
  /// Chapters already on disk are skipped, a failed chapter does not abort
  /// the rest, and the cache cap still applies (so a long book may evict its
  /// own earliest chapters — the count shown is what was attempted).
  Future<void> downloadBook() async {
    if (!state.isCurrentChapter) return;
    final active = _bookDownloader;
    if (active != null) {
      // Only a paused or cancelled run may still be unwinding.
      if (state.bookDownloading && !state.bookDownloadPaused) return;
      await active.future;
      if (!state.isCurrentChapter) return;
    }
    final book = state.book!;
    final total = AudioBibleService.chapterCount(book);
    if (total == null) return;
    final cache = await _ensureCache();
    final token = ++_bookDownloadToken;
    final done = Completer<void>();
    _bookDownloader = done;
    final start = state.bookDownloadPaused ? (state.bookDownloadDone ?? 0) : 0;
    state = state.copyWith(
      bookDownloadDone: start,
      bookDownloadTotal: total,
      bookDownloadPaused: false,
      failure: null,
    );
    final client = _newClient();
    _bookDownloadClient = client;
    try {
      for (var chapter = start + 1; chapter <= total; chapter++) {
        if (token != _bookDownloadToken) break;
        if (!state.isCurrentChapter || state.book != book) break;
        final id = AudioBibleService.chapterId(book, chapter);
        // The single-chapter download may already be writing this one; two
        // writers on the same `.part` file corrupt it.
        if (!_chapterDownloaders.containsKey(id) && !await cache.has(id)) {
          final url = AudioBibleService.urlFor(book, chapter);
          if (url != null) {
            try {
              final response =
                  await client.send(http.Request('GET', Uri.parse(url)));
              if (response.statusCode == HttpStatus.ok) {
                await cache.storeStream(
                  id,
                  response.stream,
                  totalBytes: response.contentLength,
                  protect: _playingChapterIds,
                  onProgress: (received, totalBytes) {
                    if (token != _bookDownloadToken) {
                      throw const _DownloadStopped();
                    }
                  },
                );
              }
            } on _DownloadStopped {
              rethrow;
            } catch (_) {
              // Keep going: one unreachable chapter should not cost the book.
            }
          }
        }
        if (token != _bookDownloadToken) break;
        state = state.copyWith(bookDownloadDone: chapter);
      }
    } on _DownloadStopped {
      // Paused or cancelled: keep or clear the counters as the control set.
    } finally {
      client.close();
      await _refreshCacheInfo();
      if (token == _bookDownloadToken) {
        state = state.copyWith(
          bookDownloadDone: null,
          bookDownloadTotal: null,
          bookDownloadPaused: false,
        );
      }
      if (identical(_bookDownloadClient, client)) _bookDownloadClient = null;
      if (identical(_bookDownloader, done)) _bookDownloader = null;
      if (!done.isCompleted) done.complete();
    }
  }

  /// Pauses the book download after the current chapter step stops.
  void pauseBookDownload() {
    if (!state.bookDownloading || state.bookDownloadPaused) return;
    _bookDownloadToken++;
    _bookDownloadClient?.close();
    state = state.copyWith(bookDownloadPaused: true);
  }

  /// Cancels the book download; already finished chapters stay downloaded.
  void cancelBookDownload() {
    if (!state.bookDownloading) return;
    _bookDownloadToken++;
    _bookDownloadClient?.close();
    state = state.copyWith(
      bookDownloadDone: null,
      bookDownloadTotal: null,
      bookDownloadPaused: false,
    );
  }

  /// Removes this chapter's download. The file the player is holding is never
  /// deleted underneath it, so playback stops first and the chapter goes away
  /// with its download.
  Future<void> removeDownload() async {
    if (!state.isCurrentChapter) return;
    final id = AudioBibleService.chapterId(state.book!, state.chapter!);
    await stop();
    final cache = await _ensureCache();
    final file = await cache.fileFor(id);
    if (await file.exists()) await file.delete();
    await _refreshCacheInfo();
  }

  /// Clears every download. Playback stops first, because the player may be
  /// reading one of the files this is about to delete.
  Future<void> clearCache() async {
    if (state.isCurrentChapter) await stop();
    final cache = await _ensureCache();
    await cache.clear();
    await _refreshCacheInfo();
  }

  /// Stops playback and forgets the chapter, so the mini player goes away.
  Future<void> stop() async {
    _loadToken++;
    _clearSleepTimer();
    await _player?.stop();
    _loadedChapterId = null;
    _consumedCompletion = null;
    _pendingStartVerse = null;
    _timelineChapterId = null;
    _timelineVerses = const [];
    _timelineDuration = null;
    _lastRecordedPosition = Duration.zero;
    state = AudioBibleState(
      speed: state.speed,
      followAudio: state.followAudio,
      advanceMode: state.advanceMode,
      cacheBytes: state.cacheBytes,
    );
  }

  /// The state a loaded chapter would produce. A test cannot start the
  /// platform player, so it seeds the state instead.
  @visibleForTesting
  void debugSetState(AudioBibleState value) => state = value;

  /// Drives the read-along load in a test, without a database or a player.
  @visibleForTesting
  Future<void> debugLoadTimeline(String book, int chapter) =>
      _loadTimeline(book, chapter);
}

final audioBibleProvider =
    NotifierProvider<AudioBibleNotifier, AudioBibleState>(
        AudioBibleNotifier.new);
