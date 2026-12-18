import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:langusic/models/models.dart';
import 'package:langusic/services/api_client.dart';

void main() {
  group('ApiClient', () {
    ApiClient client(http.Response Function(http.Request) handler) =>
        ApiClient(client: MockClient((r) async => handler(r)), baseUrl: 'http://api.test');

    test('search parses songs and sends the query', () async {
      late Uri seen;
      final api = client((r) {
        seen = r.url;
        return http.Response(
          jsonEncode({
            'isLink': false,
            'results': [
              {'videoId': 'kJQP7kiw5Fk', 'title': 'Despacito', 'artist': 'Luis Fonsi', 'thumbnailUrl': 'x'},
            ],
          }),
          200,
        );
      });
      final res = await api.searchSongs('Despacito');
      expect(seen.path, '/api/v1/songs/search');
      expect(seen.queryParameters['q'], 'Despacito');
      expect(res.songs.single.videoId, 'kJQP7kiw5Fk');
    });

    test('server error message is shown to the learner', () async {
      final api = client((_) => http.Response(jsonEncode({'detail': 'Song search is not set up'}), 503));
      expect(() => api.searchSongs('x'), throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Song search is not set up')));
    });

    test('lyrics: unsupported song', () async {
      final api = client((_) => http.Response(jsonEncode({'supported': false, 'lines': []}), 200));
      final l = await api.lyrics(const Song(videoId: 'v', title: 't', artist: 'a', thumbnailUrl: ''));
      expect(l.supported, isFalse);
      expect(l.lines, isEmpty);
    });

    test('lyrics keep non-English text intact', () async {
      final api = client(
        (_) => http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'supported': true,
              'lines': [
                {'startMs': 1200, 'text': 'Esta noche vamos a reír juntos'},
              ],
            }),
          ),
          200,
        ),
      );
      final l = await api.lyrics(const Song(videoId: 'v', title: 't', artist: 'a', thumbnailUrl: ''));
      expect(l.lines.single.text, 'Esta noche vamos a reír juntos');
      expect(l.lines.single.startMs, 1200);
    });

    test('network failure gives a friendly message', () async {
      final api = ApiClient(client: MockClient((_) => throw Exception('offline')), baseUrl: 'http://api.test');
      expect(() => api.searchSongs('x'), throwsA(isA<ApiException>()));
    });
  });
}
