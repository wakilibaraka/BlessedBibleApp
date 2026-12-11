import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
      timeout: const Duration(minutes: 20),
      writeResponseOnFailure: true,
      responseDataCallback: (data) async {
        if (data == null || data.isEmpty) throw StateError('No measurements');
        final directory = Directory('build/perf')..createSync(recursive: true);
        final target = data.remove('platform');
        File('${directory.path}/$target.json')
            .writeAsStringSync(jsonEncode(data));
      },
    );
