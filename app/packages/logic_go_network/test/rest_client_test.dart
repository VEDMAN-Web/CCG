import 'dart:convert';
import 'dart:io';

import 'package:logic_go_network/network.dart';
import 'package:test/test.dart';

void main() {
  late HttpServer server;
  late String base;

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    base = 'http://127.0.0.1:${server.port}';
    server.listen((req) async {
      final res = req.response;
      if (req.uri.path == '/ok') {
        res.headers.contentType = ContentType.json;
        res.write(jsonEncode({'status': true, 'message': 'fine', 'body': {'auth': req.headers.value('authorization')}}));
      } else if (req.uri.path == '/html') {
        res.statusCode = 502;
        res.write('<html>bad gateway</html>');
      } else {
        res.statusCode = 404;
        res.headers.contentType = ContentType.json;
        res.write(jsonEncode({'status': false, 'message': 'not found'}));
      }
      await res.close();
    });
  });

  tearDown(() => server.close(force: true));

  test('returns JSON body and passes headers', () async {
    final c = RestClient(baseUrl: base);
    final r = await c.get(APIType.protected, path: '/ok', headers: {'Authorization': 'Bearer abc'});
    expect(r.data['status'], true);
    expect(r.data['body']['auth'], 'Bearer abc');
  });

  test('HTTP error with JSON body is returned, not thrown', () async {
    final r = await RestClient(baseUrl: base).post(APIType.public, {'a': 1}, path: '/missing');
    expect(r.statusCode, 404);
    expect(r.data['status'], false);
    expect(r.data['message'], 'not found');
  });

  test('non-JSON reply becomes a status:false map', () async {
    final r = await RestClient(baseUrl: base).get(APIType.public, path: '/html');
    expect(r.data, isA<Map>());
    expect(r.data['status'], false);
  });

  test('no connection becomes a friendly status:false map', () async {
    final r = await RestClient(baseUrl: 'http://127.0.0.1:1', connectionTO: 2000).get(APIType.public, path: '/x');
    expect(r.data['status'], false);
    expect(r.data['message'], contains('internet'));
  });

  test('form data uploads work', () async {
    final r = await RestClient(baseUrl: base).postFormData(APIType.protected, {'name': 'card'}, path: '/ok');
    expect(r.data['status'], true);
  });
}
