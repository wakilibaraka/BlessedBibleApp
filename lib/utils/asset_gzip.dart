import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'package:path/path.dart';

/// Streams [gzBytes] through [gzip.decoder] on a background isolate directly
/// into [destPath] in 256 KB input slices.
///
/// Running decompression in a worker isolate keeps the UI thread responsive
/// during first-launch initialization (e.g. `bible.db.gz`), and passing
/// [TransferableTypedData] avoids copying the compressed buffer.
/// When [atomicRename] is true, output goes to `<destPath>.tmp` first and is
/// atomically renamed only after flush/close succeeds.
Future<void> decompressGzipBytesToFile(
  Uint8List gzBytes,
  String destPath, {
  bool atomicRename = true,
  void Function(double fraction)? onProgress,
}) async {
  await Directory(dirname(destPath)).create(recursive: true);
  final writePath = atomicRename ? '$destPath.tmp' : destPath;
  final writeFile = File(writePath);
  if (await writeFile.exists()) {
    await writeFile.delete();
  }

  final transferable = TransferableTypedData.fromList([gzBytes]);
  final receivePort = ReceivePort();
  final errorPort = ReceivePort();
  final completer = Completer<void>();

  void cleanupPartial() {
    try {
      if (writeFile.existsSync()) {
        writeFile.deleteSync();
      }
    } catch (_) {}
  }

  late final StreamSubscription<dynamic> portSub;
  late final StreamSubscription<dynamic> errSub;

  Future<void> closePorts() async {
    await portSub.cancel();
    await errSub.cancel();
    receivePort.close();
    errorPort.close();
  }

  portSub = receivePort.listen((message) async {
    if (message is double) {
      onProgress?.call(message);
    } else if (message == null) {
      await closePorts();
      if (!completer.isCompleted) {
        completer.complete();
      }
    } else if (message is List &&
        message.length >= 2 &&
        message[0] == 'error') {
      await closePorts();
      cleanupPartial();
      if (!completer.isCompleted) {
        completer.completeError(
          FormatException('Failed to decompress gzip asset: ${message[1]}'),
        );
      }
    }
  });

  errSub = errorPort.listen((message) async {
    await closePorts();
    cleanupPartial();
    if (!completer.isCompleted) {
      completer.completeError(
        StateError('Decompression isolate error: $message'),
      );
    }
  });

  try {
    await Isolate.spawn(
      _decompressWorker,
      _DecompressArgs(receivePort.sendPort, transferable, writePath),
      onError: errorPort.sendPort,
    );
  } catch (e, st) {
    await closePorts();
    cleanupPartial();
    Error.throwWithStackTrace(e, st);
  }

  await completer.future;
  if (atomicRename) {
    await writeFile.rename(destPath);
  }
}

/// Best-effort cleanup of leftover `.tmp` extraction files (and interrupted
/// `bbe_seed.tmp.db` copies) in [rootDir] and its `packs/` subdirectory.
Future<void> cleanupStaleTempFiles(Directory rootDir) async {
  final dirs = [rootDir, Directory(join(rootDir.path, 'packs'))];
  for (final dir in dirs) {
    try {
      if (!await dir.exists()) continue;
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is File) {
          final name = basename(entity.path);
          if (name.endsWith('.tmp') || name == 'bbe_seed.tmp.db') {
            try {
              await entity.delete();
            } catch (_) {}
          }
        }
      }
    } catch (_) {}
  }
}

class _DecompressArgs {
  final SendPort sendPort;
  final TransferableTypedData payload;
  final String outputPath;

  const _DecompressArgs(this.sendPort, this.payload, this.outputPath);
}

class _RandomAccessFileSink implements Sink<List<int>> {
  final RandomAccessFile _raf;
  int bytesWritten = 0;

  _RandomAccessFileSink(this._raf);

  @override
  void add(List<int> data) {
    _raf.writeFromSync(data);
    bytesWritten += data.length;
  }

  @override
  void close() {}
}

void _decompressWorker(_DecompressArgs args) {
  RandomAccessFile? raf;
  try {
    final bytes = args.payload.materialize().asUint8List();
    if (bytes.length < 18 || bytes[0] != 0x1f || bytes[1] != 0x8b) {
      throw FormatException(
        'Invalid or truncated gzip header (${bytes.length} bytes)',
      );
    }

    raf = File(args.outputPath).openSync(mode: FileMode.write);
    final sink = _RandomAccessFileSink(raf);
    final decoder = gzip.decoder.startChunkedConversion(sink);
    const slice = 256 * 1024;
    for (var off = 0; off < bytes.length; off += slice) {
      final end = (off + slice > bytes.length) ? bytes.length : off + slice;
      decoder.addSlice(bytes, off, end, end == bytes.length);
      args.sendPort.send(end / bytes.length);
    }
    decoder.close();

    // Dart's native zlib wrapper does not always fail on streams truncated
    // before the 8-byte trailer, so verify the RFC 1952 ISIZE trailer too.
    final tail = bytes.length - 4;
    final expectedSize = bytes[tail] |
        (bytes[tail + 1] << 8) |
        (bytes[tail + 2] << 16) |
        (bytes[tail + 3] << 24);
    if ((sink.bytesWritten & 0xffffffff) != expectedSize) {
      throw FormatException(
        'Truncated gzip stream: decoded ${sink.bytesWritten} bytes, '
        'expected $expectedSize mod 2^32',
      );
    }

    raf.flushSync();
    raf.closeSync();
    raf = null;
    args.sendPort.send(null);
  } catch (e) {
    try {
      raf?.closeSync();
    } catch (_) {}
    try {
      final f = File(args.outputPath);
      if (f.existsSync()) {
        f.deleteSync();
      }
    } catch (_) {}
    args.sendPort.send(['error', '$e']);
  }
}
