import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/config.dart';
import '../models/models.dart';

class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class SearchResult {
  const SearchResult({required this.isLink, required this.songs});
  final bool isLink;
  final List<Song> songs;
}

/// Talks to the Langusic backend. Keys for YouTube and the AI models stay on the server.
class ApiClient {
  ApiClient({http.Client? client, String? baseUrl}) : _http = client ?? http.Client(), _base = baseUrl ?? AppConfig.apiBaseUrl;

  final http.Client _http;
  final String _base;
  static const _timeout = Duration(seconds: 12);

  Future<SearchResult> searchSongs(String query) async {
    final body = await _get('/api/v1/songs/search', {'q': query});
    final songs = ((body['results'] as List?) ?? const []).map((e) => Song.fromJson(e as Map<String, dynamic>)).toList();
    return SearchResult(isLink: body['isLink'] == true, songs: songs);
  }

  Future<SongLyrics> lyrics(Song song, {double? durationSeconds}) async {
    final body = await _get('/api/v1/songs/lyrics', {
      'title': song.title,
      'artist': song.artist,
      if (durationSeconds != null && durationSeconds > 0) 'duration': durationSeconds.toStringAsFixed(0),
    });
    return SongLyrics.fromJson(body);
  }

  Future<Map<String, dynamic>> _get(String path, Map<String, String> params) async {
    final uri = Uri.parse('$_base$path').replace(queryParameters: params);
    http.Response resp;
    try {
      resp = await _http.get(uri).timeout(_timeout);
    } on TimeoutException {
      throw ApiException('The server took too long to answer. Check your connection and try again.');
    } catch (_) {
      throw ApiException('Could not reach the Langusic server. Check your connection and try again.');
    }
    Map<String, dynamic> body;
    try {
      body = jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException('The server sent an answer the app could not read (status ${resp.statusCode}).');
    }
    if (resp.statusCode != 200) {
      throw ApiException((body['detail'] as String?) ?? 'Something went wrong (status ${resp.statusCode}).');
    }
    return body;
  }
}
