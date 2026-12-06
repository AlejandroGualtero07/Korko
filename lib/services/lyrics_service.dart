import 'dart:convert';
import 'package:http/http.dart' as http;

class LyricsService {
  const LyricsService();

  Future<List<String>> fetchLyrics({
    required String title,
    required String artist,
    String? album,
  }) async {
    final cleanTitle = title.trim();
    final cleanArtist = artist.trim();
    if (cleanTitle.isEmpty) {
      return const ['Letra no disponible.'];
    }

    try {
      final getUri = Uri.https('lrclib.net', '/api/get', {
        'track_name': cleanTitle,
        if (cleanArtist.isNotEmpty) 'artist_name': cleanArtist,
        if (album != null && album.trim().isNotEmpty && album != 'Single')
          'album_name': album.trim(),
      });

      final res = await http.get(getUri).timeout(const Duration(seconds: 7));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final lines = _extractLines(decoded);
        if (lines.isNotEmpty) return lines;
      }
    } catch (_) {}

    try {
      final query = cleanArtist.isNotEmpty ? '$cleanTitle$cleanArtist' : cleanTitle;
      final searchUri = Uri.https('lrclib.net', '/api/search', {
        'q': query,
      });

      final res = await http.get(searchUri).timeout(const Duration(seconds: 7));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is List && decoded.isNotEmpty) {
          for (final entry in decoded) {
            if (entry is Map<String, dynamic>) {
              final lines = _extractLines(entry);
              if (lines.isNotEmpty) return lines;
            }
          }
        }
      }
    } catch (_) {}

    if (cleanArtist.isNotEmpty) {
      try {
        final titleOnlyUri = Uri.https('lrclib.net', '/api/search', {
          'q': cleanTitle,
        });
        final res =
            await http.get(titleOnlyUri).timeout(const Duration(seconds: 6));
        if (res.statusCode == 200) {
          final decoded = jsonDecode(res.body);
          if (decoded is List && decoded.isNotEmpty) {
            for (final entry in decoded) {
              if (entry is Map<String, dynamic>) {
                final lines = _extractLines(entry);
                if (lines.isNotEmpty) return lines;
              }
            }
          }
        }
      } catch (_) {}
    }

    return const ['Letra no disponible.'];
  }

  List<String> _extractLines(Map<String, dynamic> json) {
    final synced = (json['syncedLyrics'] as String?)?.trim();
    if (synced != null && synced.isNotEmpty) {
      final parsed = synced
          .split('\n')
          .map(
            (line) => line
                .replaceFirst(
                  RegExp(r'^\[\d{2}:\d{2}(?:\.\d{2,3})?\]\s*'),
                  '',
                )
                .trim(),
          )
          .where((line) => line.isNotEmpty)
          .toList();
      if (parsed.isNotEmpty) return parsed;
    }

    final plain = (json['plainLyrics'] as String?)?.trim();
    if (plain != null && plain.isNotEmpty) {
      final parsed = plain
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList();
      if (parsed.isNotEmpty) return parsed;
    }

    return const [];
  }
}