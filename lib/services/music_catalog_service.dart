import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/song_item.dart';
import 'playable_stream_service.dart';

const List<SongItem> sampleSongs = [
  SongItem(
    id: 'korko_base_1',
    title: 'After Hours',
    artist: 'The Weeknd',
    album: 'After Hours',
    coverUrl: 'https://picsum.photos/seed/afterhours/600',
    streamUrl:
        'https://ia800305.us.archive.org/16/items/testmp3testfile/mpthreetest.mp3',
    duration: Duration(seconds: 32),
    accentGlow: Color(0xFFFF5500),
    lyrics: ['Cargando letra...'],
  ),
  SongItem(
    id: 'korko_base_2',
    title: 'La Canción',
    artist: 'J Balvin & Bad Bunny',
    album: 'OASIS',
    coverUrl: 'https://picsum.photos/seed/lacancion/600',
    streamUrl:
        'https://ia800305.us.archive.org/16/items/testmp3testfile/mpthreetest.mp3',
    duration: Duration(seconds: 32),
    accentGlow: Color(0xFFAE52FF),
    lyrics: ['Cargando letra...'],
  ),
];

String _normalizeText(String input) {
  const accents = {
    'á': 'a',
    'à': 'a',
    'ä': 'a',
    'â': 'a',
    'é': 'e',
    'è': 'e',
    'ë': 'e',
    'ê': 'e',
    'í': 'i',
    'ì': 'i',
    'ï': 'i',
    'î': 'i',
    'ó': 'o',
    'ò': 'o',
    'ö': 'o',
    'ô': 'o',
    'ú': 'u',
    'ù': 'u',
    'ü': 'u',
    'û': 'u',
    'ñ': 'n',
  };
  final lower = input.toLowerCase().trim();
  final buf = StringBuffer();
  for (final ch in lower.split('')) {
    buf.write(accents[ch] ?? ch);
  }
  return buf.toString();
}

class MusicCatalogService {
  const MusicCatalogService();

  SongItem _resolveFallbackTrack() {
    final fallbacks = const PlayableStreamService().getPlayableFallbackTracks();
    return fallbacks.isNotEmpty ? fallbacks.first : sampleSongs.first;
  }

  Future<List<SongItem>> fetchInitialSongs() async {
    return searchSongs('top hits', limit: 50);
  }

  Future<List<SongItem>> searchByArtist(
    String artistName, {
    int limit = 100,
  }) async {
    final trimmed = artistName.trim();
    if (trimmed.isEmpty) return const [];

    final fallbackTrack = _resolveFallbackTrack();

    try {
      final results = await Future.wait([
        _queryDeezer(
          trimmed,
          limit: limit.clamp(1, 100),
          fallbackTrack: fallbackTrack,
        ),
        _queryItunes(
          term: trimmed,
          attribute: 'artistTerm',
          limit: limit.clamp(1, 150),
          fallbackTrack: fallbackTrack,
        ),
        _queryItunes(
          term: trimmed,
          limit: limit.clamp(1, 150),
          fallbackTrack: fallbackTrack,
        ),
      ]);

      final unique = _deduplicateSongs([
        ...results[0],
        ...results[1],
        ...results[2],
      ]);
      if (unique.isNotEmpty) {
        return _rankResults(unique, trimmed);
      }
    } catch (_) {}

    return searchSongs(trimmed, limit: limit);
  }

  Future<List<SongItem>> searchSongs(String query, {int limit = 100}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    final fallbackTrack = _resolveFallbackTrack();

    try {
      final words = trimmed
          .split(RegExp(r'\s+'))
          .where((w) => w.trim().isNotEmpty)
          .toList();

      final futures = <Future<List<SongItem>>>[
        _queryDeezer(trimmed, limit: 60, fallbackTrack: fallbackTrack),
        _queryItunes(term: trimmed, limit: 60, fallbackTrack: fallbackTrack),
      ];

      if (words.length >= 2) {
        futures.add(
          _queryDeezer(words.join(' '), limit: 40, fallbackTrack: fallbackTrack),
        );
        futures.add(
          _queryItunes(term: words.last, limit: 35, fallbackTrack: fallbackTrack),
        );
        futures.add(
          _queryItunes(term: words.first, limit: 35, fallbackTrack: fallbackTrack),
        );
      }

      final batches = await Future.wait(futures);
      final combined = <SongItem>[];
      for (final b in batches) {
        combined.addAll(b);
      }

      var unique = _deduplicateSongs(combined);

      if (unique.isEmpty) {
        unique = await _queryYtDlpSearch(trimmed, fallbackTrack: fallbackTrack);
      }

      if (unique.isEmpty) return const [];
      final ranked = _rankResults(unique, trimmed);
      return ranked.take(limit).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<SongItem>> _queryYtDlpSearch(
    String term, {
    required SongItem fallbackTrack,
  }) async {
    try {
      final result = await Process.run(
        'yt-dlp',
        [
          'ytsearch12:$term',
          '--dump-json',
          '--no-warnings',
          '--skip-download',
        ],
      ).timeout(const Duration(seconds: 12));

      if (result.exitCode != 0) return const [];

      final lines = (result.stdout as String)
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty);

      final songs = <SongItem>[];
      var i = 0;
      for (final line in lines) {
        try {
          final map = jsonDecode(line) as Map<String, dynamic>;
          final rawTitle = (map['title'] as String?)?.trim() ?? '';
          if (rawTitle.isEmpty) continue;

          final uploader = (map['artist'] as String?)?.trim() ??
              (map['uploader'] as String?)?.trim() ??
              (map['channel'] as String?)?.trim() ??
              'Artista';

          final thumb = (map['thumbnail'] as String?)?.trim();
          final cover = (thumb != null && thumb.isNotEmpty)
              ? thumb
              : 'https://picsum.photos/seed/${Uri.encodeComponent('$rawTitle$i')}/600';

          final durSec = (map['duration'] as num?)?.toInt() ?? 0;

          songs.add(
            SongItem(
              id: (map['id'] as String?) ?? 'yt_${rawTitle}_$i',
              title: rawTitle,
              artist: uploader,
              album: 'Single',
              coverUrl: cover,
              streamUrl: fallbackTrack.streamUrl,
              duration:
                  durSec > 0 ? Duration(seconds: durSec) : fallbackTrack.duration,
              accentGlow: i.isEven
                  ? const Color(0xFFFF5500)
                  : const Color(0xFFAE52FF),
              lyrics: const ['Cargando letra...'],
            ),
          );
          i++;
        } catch (_) {}
      }
      return songs;
    } catch (_) {
      return const [];
    }
  }

  List<SongItem> _rankResults(List<SongItem> songs, String query) {
    final normQuery = _normalizeText(query);
    final tokens = normQuery
        .split(RegExp(r'[^a-z0-9]+'))
        .map((t) => t.trim())
        .where((t) => t.length >= 2)
        .toList();

    if (tokens.isEmpty) return songs;

    final scored = <({SongItem song, int score})>[];
    for (final song in songs) {
      final titleNorm = _normalizeText(song.title);
      final artistNorm = _normalizeText(song.artist);
      final albumNorm = _normalizeText(song.album);
      final hay = '$titleNorm $artistNorm $albumNorm';
      var score = 0;

      if (artistNorm == normQuery) {
        score += 90;
      } else if (artistNorm.contains(normQuery)) {
        score += 45;
      }

      if (titleNorm == normQuery) {
        score += 100;
      } else if (titleNorm.startsWith(normQuery)) {
        score += 50;
      } else if (titleNorm.contains(normQuery)) {
        score += 30;
      }

      for (final token in tokens) {
        if (artistNorm.contains(token)) {
          score += 12;
        } else if (titleNorm.contains(token)) {
          score += 10;
        } else if (hay.contains(token)) {
          score += 2;
        }
      }

      scored.add((song: song, score: score));
    }

    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.map((e) => e.song).toList();
  }

  Future<List<SongItem>> _queryDeezer(
    String term, {
    required int limit,
    required SongItem fallbackTrack,
  }) async {
    try {
      final uri = Uri.https('api.deezer.com', '/search', {
        'q': term,
        'limit': limit.toString(),
      });
      final response = await http.get(uri).timeout(const Duration(seconds: 9));
      if (response.statusCode != 200) return const [];

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final data = decoded['data'] as List<dynamic>? ?? const [];

      final songs = <SongItem>[];
      for (var i = 0; i < data.length; i++) {
        final item = data[i] as Map<String, dynamic>;
        final title = (item['title'] as String?)?.trim();
        final artistObj = item['artist'] as Map<String, dynamic>?;
        final albumObj = item['album'] as Map<String, dynamic>?;
        final artist = (artistObj?['name'] as String?)?.trim();
        if (title == null || title.isEmpty || artist == null || artist.isEmpty) {
          continue;
        }

        final album = (albumObj?['title'] as String?)?.trim();
        final cleanAlbum =
            (album != null && album.isNotEmpty) ? album : 'Single';

        final cover = (albumObj?['cover_xl'] as String?) ??
            (albumObj?['cover_big'] as String?) ??
            (albumObj?['cover_medium'] as String?) ??
            'https://picsum.photos/seed/${Uri.encodeComponent('$title$i')}/600';

        final trackId = item['id']?.toString() ?? 'dz_${title}_$i';
        final sec = (item['duration'] as int?) ?? 0;

        songs.add(
          SongItem(
            id: trackId,
            title: title,
            artist: artist,
            album: cleanAlbum,
            coverUrl: cover,
            streamUrl: fallbackTrack.streamUrl,
            duration: sec > 0 ? Duration(seconds: sec) : fallbackTrack.duration,
            accentGlow: i.isEven
                ? const Color(0xFFFF5500)
                : const Color(0xFFAE52FF),
            lyrics: const ['Cargando letra...'],
          ),
        );
      }
      return songs;
    } catch (_) {
      return const [];
    }
  }

  Future<List<SongItem>> _queryItunes({
    required String term,
    required int limit,
    required SongItem fallbackTrack,
    String? attribute,
  }) async {
    try {
      final params = <String, String>{
        'term': term,
        'media': 'music',
        'entity': 'song',
        'limit': limit.toString(),
      };
      if (attribute != null && attribute.isNotEmpty) {
        params['attribute'] = attribute;
      }

      final uri = Uri.https('itunes.apple.com', '/search', params);
      final response = await http.get(uri).timeout(const Duration(seconds: 9));
      if (response.statusCode != 200) return const [];

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final results = decoded['results'] as List<dynamic>? ?? const [];

      final songs = <SongItem>[];
      for (var i = 0; i < results.length; i++) {
        final item = results[i] as Map<String, dynamic>;
        final title = (item['trackName'] as String?)?.trim();
        final artist = (item['artistName'] as String?)?.trim();
        if (title == null || title.isEmpty || artist == null || artist.isEmpty) {
          continue;
        }

        final album =
            (item['collectionName'] as String?)?.trim().isNotEmpty == true
                ? (item['collectionName'] as String).trim()
                : 'Single';

        final rawArtwork = (item['artworkUrl100'] as String?) ?? '';
        final highResCover = rawArtwork.isNotEmpty
            ? rawArtwork.replaceAll('100x100bb', '600x600bb')
            : 'https://picsum.photos/seed/${Uri.encodeComponent('$title$i')}/600';

        final trackId = item['trackId']?.toString() ?? 'it_${title}_$i';

        songs.add(
          SongItem(
            id: trackId,
            title: title,
            artist: artist,
            album: album,
            coverUrl: highResCover,
            streamUrl: fallbackTrack.streamUrl,
            duration: fallbackTrack.duration,
            accentGlow: i.isEven
                ? const Color(0xFFFF5500)
                : const Color(0xFFAE52FF),
            lyrics: const ['Cargando letra...'],
          ),
        );
      }
      return songs;
    } catch (_) {
      return const [];
    }
  }

  List<SongItem> _deduplicateSongs(List<SongItem> input) {
    final seenKeys = <String>{};
    final unique = <SongItem>[];
    for (final song in input) {
      final key =
          '${_normalizeText(song.title)}|${_normalizeText(song.artist)}';
      if (seenKeys.add(key)) {
        unique.add(song);
      }
    }
    return unique;
  }
}