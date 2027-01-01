import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// On-disk storage for chapters the listener chose to keep.
///
/// The default is streaming, so this directory can legitimately stay empty.
/// A hard cap keeps a listener who downloads carelessly from filling the
/// device: the oldest chapters are dropped until the newest fit.
class AudioCacheService {
  AudioCacheService(this.root, {this.maxBytes = defaultMaxBytes});

  /// 200 MB is roughly a month of daily chapters, or a whole short book.
  static const int defaultMaxBytes = 200 * 1024 * 1024;

  final Directory root;
  final int maxBytes;

  /// The cache the app actually uses: `<support>/audio_bible`.
  ///
  /// Defined once so the player and Settings → Storage always measure and
  /// clear the same directory.
  static Future<AudioCacheService> openDefault({
    int maxBytes = defaultMaxBytes,
  }) async {
    final support = await getApplicationSupportDirectory();
    return AudioCacheService(
      Directory('${support.path}${Platform.pathSeparator}audio_bible'),
      maxBytes: maxBytes,
    );
  }

  Future<Directory> ensureRoot() async {
    if (!await root.exists()) await root.create(recursive: true);
    return root;
  }

  /// Chapter ids contain a colon and spaces ("1 corinthians:13"); flatten them
  /// so the file name is portable and stable across platforms.
  static String fileNameFor(String chapterId) {
    final safe = chapterId
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return '${safe.isEmpty ? 'chapter' : safe}.mp3';
  }

  Future<File> fileFor(String chapterId) async {
    final dir = await ensureRoot();
    return File('${dir.path}/${fileNameFor(chapterId)}');
  }

  Future<bool> has(String chapterId) async =>
      (await fileFor(chapterId)).exists();

  /// A finished chapter, or the partial file of one still being written.
  ///
  /// Both count as stored bytes: a download the OS killed leaves a `.mp3.part`
  /// behind, and ignoring it lets those pile up on disk outside the cap and
  /// outside what Settings → Storage reports.
  static bool _isChapterFile(String path) =>
      path.endsWith('.mp3') || path.endsWith('.mp3.part');

  Future<int> totalBytes() async {
    if (!await root.exists()) return 0;
    var total = 0;
    await for (final entity in root.list()) {
      if (entity is File && _isChapterFile(entity.path)) {
        total += await entity.length();
      }
    }
    return total;
  }

  /// Drops the oldest downloads (by modified time) until [incomingBytes] more
  /// would fit under [maxBytes]. [keep] is never deleted — it holds the file
  /// the caller is writing right now, plus any chapter the player is still
  /// reading.
  Future<void> trimToCap({
    int incomingBytes = 0,
    Set<String> keep = const {},
  }) async {
    if (!await root.exists()) return;
    final files = <File>[];
    await for (final entity in root.list()) {
      if (entity is File && _isChapterFile(entity.path)) files.add(entity);
    }
    if (files.isEmpty) return;
    var total = 0;
    final stats = <File, int>{};
    for (final file in files) {
      final length = await file.length();
      stats[file] = length;
      total += length;
    }
    if (total + incomingBytes <= maxBytes) return;
    final keepNames = keep.map(fileNameFor).toSet();
    files
        .sort((a, b) => a.statSync().modified.compareTo(b.statSync().modified));
    for (final file in files) {
      if (total + incomingBytes <= maxBytes) break;
      final name = file.uri.pathSegments.last;
      // A partial file carries its chapter's name plus ".part".
      final chapterName = name.endsWith('.part')
          ? name.substring(0, name.length - '.part'.length)
          : name;
      if (keepNames.contains(chapterName)) continue;
      try {
        await file.delete();
        total -= stats[file] ?? 0;
      } on FileSystemException {
        // A file the OS already removed is not an error here.
      }
    }
  }

  /// How often the cap is re-checked while a download of unknown length is
  /// still streaming in. Small enough that a 200 MB cap cannot be blown by
  /// more than this before the next eviction.
  static const int capCheckInterval = 512 * 1024;

  /// Writes [chunks] to this chapter's file, enforcing the cap as it goes.
  ///
  /// With a Content-Length the space is reserved up front; without one (a
  /// chunked response) the partial size is counted against the cap every
  /// [capCheckInterval] bytes, so the 200 MB limit holds either way. The
  /// chapter being written is never evicted, and neither is anything in
  /// [protect] — the chapter that is playing right now.
  ///
  /// [startOffset] appends to an existing `.part` file of that many bytes
  /// instead of starting over, so an HTTP Range resume does not download the
  /// beginning twice. [keepPartialOnError] leaves the `.part` file behind when
  /// the stream stops early, which is what makes a pause resumable.
  Future<void> storeStream(
    String chapterId,
    Stream<List<int>> chunks, {
    int? totalBytes,
    int startOffset = 0,
    bool keepPartialOnError = false,
    Set<String> protect = const {},
    void Function(int received, int? total)? onProgress,
  }) async {
    final target = await fileFor(chapterId);
    final partial = File('${target.path}.part');
    var offset = startOffset;
    if (offset > 0 && !await partial.exists()) offset = 0;
    final sink = offset > 0
        ? partial.openWrite(mode: FileMode.append)
        : partial.openWrite();
    var received = offset;
    var lastCapCheck = offset;
    try {
      if (totalBytes != null) {
        final remaining = totalBytes > offset ? totalBytes - offset : 0;
        await trimToCap(
          incomingBytes: remaining,
          keep: {chapterId, ...protect},
        );
      }
      await for (final chunk in chunks) {
        sink.add(chunk);
        received += chunk.length;
        onProgress?.call(received, totalBytes);
        if (totalBytes == null && received - lastCapCheck >= capCheckInterval) {
          lastCapCheck = received;
          await trimToCap(
            incomingBytes: received,
            keep: {chapterId, ...protect},
          );
        }
      }
      await sink.flush();
      await sink.close();
      if (await target.exists()) await target.delete();
      await partial.rename(target.path);
      // Final pass: now that the file is on disk it is counted directly, so
      // anything that slipped in during the transfer is trimmed here.
      await trimToCap(keep: {chapterId, ...protect});
    } catch (_) {
      try {
        await sink.flush();
        await sink.close();
      } on StateError {
        // The sink may already be closed by the failure path.
      }
      if (!keepPartialOnError && await partial.exists()) {
        try {
          await partial.delete();
        } on FileSystemException {
          // Nothing else to do; the user can retry.
        }
      }
      rethrow;
    }
  }

  /// Removes a chapter's unfinished `.part` file, if one is present.
  Future<void> deletePartial(String chapterId) async {
    final target = await fileFor(chapterId);
    final partial = File('${target.path}.part');
    if (await partial.exists()) {
      try {
        await partial.delete();
      } on FileSystemException {
        // A file that already vanished is fine.
      }
    }
  }

  Future<void> clear() async {
    if (!await root.exists()) return;
    await for (final entity in root.list()) {
      if (entity is File) {
        try {
          await entity.delete();
        } on FileSystemException {
          // Ignore files that vanished mid-listing.
        }
      }
    }
  }
}
