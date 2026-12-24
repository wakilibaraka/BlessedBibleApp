import 'dart:convert';
import 'dart:io';
import 'dart:math';

class ProjectorRemote {
  ProjectorRemote._(this._server, this._key);

  final HttpServer _server;
  final String _key;

  Uri get url => Uri(
      scheme: 'http',
      host: _server.address.address,
      port: _server.port,
      path: '/$_key');

  static bool isLocalAddress(InternetAddress address) {
    final b = address.rawAddress;
    return address.type == InternetAddressType.IPv4 &&
        (b[0] == 10 ||
            (b[0] == 172 && b[1] >= 16 && b[1] <= 31) ||
            (b[0] == 192 && b[1] == 168));
  }

  static Future<ProjectorRemote> start(void Function(String) command,
      {InternetAddress? bindAddress}) async {
    final interfaces =
        await NetworkInterface.list(type: InternetAddressType.IPv4);
    final address = bindAddress ??
        interfaces.expand((i) => i.addresses).where(isLocalAddress).firstOrNull;
    if (address == null) throw const SocketException('No private IPv4 address');
    final random = Random.secure();
    final key = base64Url.encode(List.generate(18, (_) => random.nextInt(256)));
    final server = await HttpServer.bind(address, 0);
    server.idleTimeout = const Duration(seconds: 10);
    final remote = ProjectorRemote._(server, key);
    server.listen((request) async {
      final response = request.response;
      response.headers.set('Cache-Control', 'no-store');
      response.headers.set('Referrer-Policy', 'no-referrer');
      response.headers.set('Content-Security-Policy',
          "default-src 'none'; form-action 'self'; frame-ancestors 'none'");
      final path = request.uri.pathSegments;
      if (request.headers.value(HttpHeaders.hostHeader) !=
              remote.url.authority ||
          path.isEmpty ||
          path.first != key) {
        response.statusCode = HttpStatus.notFound;
      } else if (request.method == 'GET' && path.length == 1) {
        response.headers.contentType = ContentType.html;
        response.write(
            '''<!doctype html><html lang="en"><meta name="viewport" content="width=device-width, initial-scale=1"><title>Bible projector remote</title>
        <h1>Bible projector remote</h1><form method="post">
        <p><button formaction="/$key/previous">Previous verse</button></p>
        <p><button formaction="/$key/next">Next verse</button></p>
        <p><button formaction="/$key/blank">Blackout / show</button></p></form></html>''');
      } else if (request.method == 'POST' &&
          path.length == 2 &&
          request.headers.value('origin') == remote.url.origin &&
          const {'previous', 'next', 'blank'}.contains(path[1])) {
        command(path[1]);
        response.redirect(remote.url, status: HttpStatus.seeOther).ignore();
        return;
      } else {
        response.statusCode = HttpStatus.notFound;
      }
      await response.close();
    });
    return remote;
  }

  Future<void> close() async => _server.close(force: true);
}
