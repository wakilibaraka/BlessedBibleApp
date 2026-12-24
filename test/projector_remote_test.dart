import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:the_blessed_bible/services/projector_remote.dart';

void main() {
  test('the remote requires the private link and same-origin POST', () async {
    final commands = <String>[];
    final remote = await ProjectorRemote.start(commands.add,
        bindAddress: InternetAddress.loopbackIPv4);
    addTearDown(remote.close);
    final client = http.Client();
    addTearDown(client.close);
    final url = remote.url;
    final next = url.replace(path: '${url.path}/next');
    expect((await client.get(url)).body, contains('Next verse'));
    expect((await client.get(next)).statusCode, 404);
    expect((await client.post(next)).statusCode, 404);
    expect(
        (await client.post(next, headers: {'origin': 'https://example.org'}))
            .statusCode,
        404);
    expect((await client.get(url.replace(path: '/wrong'))).statusCode, 404);
    expect(commands, isEmpty);
    final response = await client.send(http.Request('POST', next)
      ..followRedirects = false
      ..headers['origin'] = url.origin);
    await response.stream.drain<void>();
    expect(response.statusCode, 303);
    expect(commands, ['next']);
  });
}
