import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:the_blessed_bible/services/translation_pack_store.dart';
import 'package:the_blessed_bible/utils/asset_gzip.dart';

void main() {
  test('decompressGzipBytesToFile round-trips multi-chunk payload atomically',
      () async {
    final tmpDir =
        await Directory.systemTemp.createTemp('blessed_bible_gzip_ok_');
    addTearDown(() async {
      if (await tmpDir.exists()) {
        await tmpDir.delete(recursive: true);
      }
    });

    // >600 KB so the 256 KB worker slice loop spans multiple chunks.
    const length = 650 * 1024;
    final original = Uint8List(length);
    for (var i = 0; i < length; i++) {
      original[i] = (i * 31 + 7) & 0xff;
    }
    final compressed = Uint8List.fromList(gzip.encode(original));

    final destPath = p.join(tmpDir.path, 'nested', 'bible.db');
    final progressValues = <double>[];

    await decompressGzipBytesToFile(
      compressed,
      destPath,
      atomicRename: true,
      onProgress: progressValues.add,
    );

    final outFile = File(destPath);
    expect(outFile.existsSync(), isTrue);
    expect(File('$destPath.tmp').existsSync(), isFalse);
    expect(await outFile.readAsBytes(), equals(original));

    expect(progressValues, isNotEmpty);
    expect(progressValues.last, closeTo(1.0, 1e-9));
    for (var i = 1; i < progressValues.length; i++) {
      expect(progressValues[i], greaterThanOrEqualTo(progressValues[i - 1]));
    }
  });

  test('decompressGzipBytesToFile cleans up partial files on corrupt input',
      () async {
    final tmpDir =
        await Directory.systemTemp.createTemp('blessed_bible_gzip_bad_');
    addTearDown(() async {
      if (await tmpDir.exists()) {
        await tmpDir.delete(recursive: true);
      }
    });

    final destPath = p.join(tmpDir.path, 'corrupt.db');
    final corrupt = Uint8List.fromList([0x1f, 0x8b, 0x08, 0x00, 0xde, 0xad]);

    await expectLater(
      decompressGzipBytesToFile(corrupt, destPath, atomicRename: true),
      throwsA(isA<FormatException>()),
    );

    expect(File(destPath).existsSync(), isFalse);
    expect(File('$destPath.tmp').existsSync(), isFalse);

    // Truncated stream (cuts off the gzip trailer) must also fail loudly.
    final full = Uint8List.fromList(gzip.encode(List.filled(4096, 42)));
    final truncated = Uint8List.sublistView(full, 0, full.length - 10);
    await expectLater(
      decompressGzipBytesToFile(truncated, destPath, atomicRename: true),
      throwsA(isA<FormatException>()),
    );

    expect(File(destPath).existsSync(), isFalse);
    expect(File('$destPath.tmp').existsSync(), isFalse);
  });

  test('cleanupStaleTempFiles deletes leftover temp files but keeps real DBs',
      () async {
    final tmpDir =
        await Directory.systemTemp.createTemp('blessed_bible_cleanup_');
    addTearDown(() async {
      if (await tmpDir.exists()) {
        await tmpDir.delete(recursive: true);
      }
    });

    final packsDir = Directory(p.join(tmpDir.path, 'packs'));
    await packsDir.create(recursive: true);

    final coreDb = File(p.join(tmpDir.path, 'bible.db'))
      ..writeAsStringSync('ok');
    final coreTmp = File(p.join(tmpDir.path, 'bible.db.tmp'))
      ..writeAsStringSync('partial');
    final bbeTmp = File(p.join(tmpDir.path, 'bbe_seed.tmp.db'))
      ..writeAsStringSync('partial');
    final packDb = File(p.join(packsDir.path, 'web.db'))
      ..writeAsStringSync('ok');
    final packTmp = File(p.join(packsDir.path, 'web.db.tmp'))
      ..writeAsStringSync('partial');

    await cleanupStaleTempFiles(tmpDir);

    expect(coreDb.existsSync(), isTrue);
    expect(packDb.existsSync(), isTrue);
    expect(coreTmp.existsSync(), isFalse);
    expect(bbeTmp.existsSync(), isFalse);
    expect(packTmp.existsSync(), isFalse);
  });

  test('bundled .db.gz assets exist and have valid gzip/SQLite headers', () {
    final paths = [
      'assets/bible/bible.db.gz',
      for (final id in TranslationPackStore.bundledPackIds)
        'assets/packs/$id.db.gz',
    ];

    const lfsPrefix = 'version https://git-lfs.github.com/spec/v1';
    const sqliteHeader = 'SQLite format 3\x00';

    for (final path in paths) {
      final file = File(path);
      expect(file.existsSync(), isTrue, reason: '$path missing from workspace');

      final raf = file.openSync(mode: FileMode.read);
      try {
        final head = raf.readSync(64);
        final headAscii = String.fromCharCodes(head.where((b) => b < 128));
        if (headAscii.startsWith(lfsPrefix)) {
          // GitHub Actions checks out without LFS binaries; existence is enough.
          continue;
        }
        expect(head.length, greaterThanOrEqualTo(10),
            reason: '$path too small');
        expect(head[0], 0x1f, reason: '$path missing gzip magic byte 0');
        expect(head[1], 0x8b, reason: '$path missing gzip magic byte 1');
      } finally {
        raf.closeSync();
      }

      // Stream the first bytes through gzip.decoder to verify SQLite header
      // without decompressing the entire 48 MB core database into RAM.
      final firstChunk = file.openSync()..setPositionSync(0);
      List<int> compressedHead;
      try {
        compressedHead = firstChunk.readSync(4096);
      } finally {
        firstChunk.closeSync();
      }
      final decoded = <int>[];
      final decoder = gzip.decoder.startChunkedConversion(
        _CaptureSink(decoded, limit: 32),
      );
      try {
        decoder.addSlice(compressedHead, 0, compressedHead.length, false);
      } catch (_) {
        // Expect partial read; close cleanly below.
      } finally {
        try {
          decoder.close();
        } catch (_) {}
      }
      expect(
        decoded.length,
        greaterThanOrEqualTo(sqliteHeader.length),
        reason: '$path did not decode SQLite header from first 4 KB',
      );
      expect(
        String.fromCharCodes(decoded.take(sqliteHeader.length)),
        sqliteHeader,
        reason: '$path decompressed content is not SQLite 3',
      );
    }
  });
}

class _CaptureSink implements Sink<List<int>> {
  final List<int> out;
  final int limit;

  _CaptureSink(this.out, {required this.limit});

  @override
  void add(List<int> data) {
    if (out.length >= limit) return;
    final need = limit - out.length;
    out.addAll(data.take(need));
  }

  @override
  void close() {}
}
