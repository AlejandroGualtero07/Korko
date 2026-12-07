import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

class YtDlpStreamService {
  const YtDlpStreamService();

  static const String tempPrefix = 'korko_track_';
  static const String _proxyBaseUrl = String.fromEnvironment(
    'KORKO_AUDIO_PROXY_URL',
    defaultValue: '',
  );

  Future<void> cleanupTempFiles() async {
    try {
      final Directory targetDir = Platform.isLinux
          ? Directory('/tmp')
          : await getTemporaryDirectory();

      if (!await targetDir.exists()) return;

      await for (final entity in targetDir.list()) {
        if (entity is File && entity.path.contains(tempPrefix)) {
          try {
            await entity.delete();
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  Future<String?> downloadAudioToTemp({
    required String title,
    required String artist,
  }) async {
    final cleanTitle =
        title.replaceAll(RegExp(r'[\u200B-\u200D\uFEFF]'), '').trim();
    final cleanArtist =
        artist.replaceAll(RegExp(r'[\u200B-\u200D\uFEFF]'), '').trim();
    final searchQuery = '$cleanTitle $cleanArtist'.trim();
    if (searchQuery.isEmpty) return null;

    await cleanupTempFiles();

    if (Platform.isLinux) {
      return _fetchAudioLinux(searchQuery);
    } else {
      return _fetchAudioMobile(
        searchQuery,
        title: cleanTitle,
        artist: cleanArtist,
      );
    }
  }

  Future<ProcessResult> _runYtDlp(
    String query,
    String template, {
    bool useBraveCookies = true,
  }) {
    final args = <String>[
      if (useBraveCookies) ...['--cookies-from-browser', 'brave'],
      '-f',
      'bestaudio[ext=m4a]/bestaudio',
      '--no-playlist',
      '--no-warnings',
      '-o',
      template,
      query,
    ];

    return Process.run(
      'yt-dlp',
      args,
      runInShell: false,
    ).timeout(const Duration(seconds: 45));
  }

  Future<String?> _fetchAudioLinux(String searchQuery) async {
    final query = 'ytsearch1:$searchQuery';
    const template = '/tmp/korko_track_%(ext)s';

    try {
      debugPrint(
        '[Korko Audio Linux] Buscando con yt-dlp (cookies brave): $query',
      );
      var res = await _runYtDlp(query, template, useBraveCookies: true);

      if (res.exitCode != 0) {
        debugPrint(
          '[Korko Audio Linux] Reintentando sin cookies: ${res.stderr}',
        );
        res = await _runYtDlp(query, template, useBraveCookies: false);
      }

      if (res.exitCode != 0) {
        debugPrint('[Korko Audio Linux] error: ${res.stderr}');
        return null;
      }

      final tmpDir = Directory('/tmp');
      final matches = tmpDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.contains(tempPrefix))
          .toList();

      if (matches.isEmpty) return null;
      matches.sort((a, b) => b.lengthSync().compareTo(a.lengthSync()));
      final bestFile = matches.first;
      if (!await bestFile.exists() || await bestFile.length() == 0) {
        return null;
      }

      debugPrint('[Korko Audio Linux] Archivo listo: ${bestFile.path}');
      return bestFile.path;
    } catch (e) {
      debugPrint('[Korko Audio Linux] Error: $e');
      return null;
    }
  }

  Future<String?> _downloadUrlToFile({
    required HttpClient client,
    required String url,
    required Directory tempDir,
    required String extension,
    int minBytes = 50000,
  }) async {
    try {
      final uri = Uri.tryParse(url);
      if (uri == null || (!uri.isScheme('http') && !uri.isScheme('https'))) {
        return null;
      }

      final req = await client.getUrl(uri).timeout(const Duration(seconds: 10));
      final res = await req.close().timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;

      final filePath =
          '${tempDir.path}/$tempPrefix${DateTime.now().millisecondsSinceEpoch}.$extension';
      final file = File(filePath);
      final sink = file.openWrite();
      await res.pipe(sink).timeout(const Duration(seconds: 25));
      await sink.flush();
      await sink.close();

      if (!await file.exists()) return null;
      final size = await file.length();
      if (size < minBytes) {
        try {
          await file.delete();
        } catch (_) {}
        return null;
      }
      return filePath;
    } catch (_) {
      return null;
    }
  }

  Future<String?> _fetchFromCustomProxy({
    required HttpClient client,
    required String title,
    required String artist,
    required String searchQuery,
    required Directory tempDir,
  }) async {
    final base = _proxyBaseUrl.trim();
    if (base.isEmpty) return null;

    try {
      final normalized =
          base.endsWith('/') ? base.substring(0, base.length - 1) : base;
      final uri = Uri.parse('$normalized/stream').replace(
        queryParameters: {
          'title': title,
          'artist': artist,
          'q': searchQuery,
        },
      );

      final req = await client.getUrl(uri).timeout(const Duration(seconds: 10));
      final res = await req.close().timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;

      final contentType = res.headers.contentType?.mimeType ?? '';
      if (contentType.startsWith('audio/')) {
        final ext = contentType.contains('mpeg') ? 'mp3' : 'm4a';
        final filePath =
            '${tempDir.path}/$tempPrefix${DateTime.now().millisecondsSinceEpoch}.$ext';
        final file = File(filePath);
        final sink = file.openWrite();
        await res.pipe(sink).timeout(const Duration(seconds: 30));
        await sink.flush();
        await sink.close();
        if (await file.exists() && await file.length() > 100000) {
          return filePath;
        }
        return null;
      }

      final body = await res.transform(utf8.decoder).join();
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final audioUrl = decoded['url']?.toString().trim() ?? '';
        if (audioUrl.isNotEmpty) {
          return await _downloadUrlToFile(
            client: client,
            url: audioUrl,
            tempDir: tempDir,
            extension: 'm4a',
            minBytes: 100000,
          );
        }
      }
    } catch (e) {
      debugPrint('[Korko Mobile Proxy] Error: $e');
    }
    return null;
  }

  Future<String?> _fetchFromInvidious({
    required HttpClient client,
    required String searchQuery,
    required Directory tempDir,
  }) async {
    const instances = <String>[
      'inv.tux.pizza',
      'invidious.nerdvpn.de',
      'vid.puffyan.us',
    ];

    for (final host in instances) {
      try {
        debugPrint('[Korko Mobile Invidious] Probando $host: $searchQuery');
        final searchUri = Uri.https(host, '/api/v1/search', {
          'q': searchQuery,
          'type': 'video',
        });
        final req =
            await client.getUrl(searchUri).timeout(const Duration(seconds: 6));
        final res = await req.close().timeout(const Duration(seconds: 6));
        if (res.statusCode != 200) continue;

        final body = await res.transform(utf8.decoder).join();
        final decoded = jsonDecode(body);
        if (decoded is! List || decoded.isEmpty) continue;

        final first = decoded.first;
        if (first is! Map<String, dynamic>) continue;
        final videoId = first['videoId']?.toString().trim() ?? '';
        if (videoId.isEmpty) continue;

        final videoUri = Uri.https(host, '/api/v1/videos/$videoId');
        final vReq =
            await client.getUrl(videoUri).timeout(const Duration(seconds: 6));
        final vRes = await vReq.close().timeout(const Duration(seconds: 6));
        if (vRes.statusCode != 200) continue;

        final vBody = await vRes.transform(utf8.decoder).join();
        final vDecoded = jsonDecode(vBody);
        if (vDecoded is! Map<String, dynamic>) continue;

        final adaptive = vDecoded['adaptiveFormats'];
        if (adaptive is! List || adaptive.isEmpty) continue;

        String? streamUrl;
        for (final item in adaptive) {
          if (item is Map<String, dynamic>) {
            final type = item['type']?.toString() ?? '';
            final url = item['url']?.toString().trim() ?? '';
            if (type.contains('audio') && url.isNotEmpty) {
              streamUrl = url;
              break;
            }
          }
        }

        if (streamUrl != null) {
          final downloaded = await _downloadUrlToFile(
            client: client,
            url: streamUrl,
            tempDir: tempDir,
            extension: 'm4a',
            minBytes: 200000,
          );
          if (downloaded != null) {
            debugPrint('[Korko Mobile Invidious] Descargado: $downloaded');
            return downloaded;
          }
        }
      } catch (e) {
        debugPrint('[Korko Mobile Invidious] Fallo en $host: $e');
      }
    }
    return null;
  }

  Future<String?> _fetchFallbackFromItunes({
    required HttpClient client,
    required String searchQuery,
    required Directory tempDir,
  }) async {
    try {
      final uri = Uri.https('itunes.apple.com', '/search', {
        'term': searchQuery,
        'media': 'music',
        'entity': 'song',
        'limit': '5',
      });

      final req = await client.getUrl(uri).timeout(const Duration(seconds: 8));
      final res = await req.close().timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;

      final body = await res.transform(utf8.decoder).join();
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) return null;
      final results = decoded['results'];
      if (results is! List || results.isEmpty) return null;

      for (final item in results) {
        if (item is Map<String, dynamic>) {
          final previewUrl = item['previewUrl']?.toString().trim() ?? '';
          if (previewUrl.startsWith('http')) {
            final filePath = await _downloadUrlToFile(
              client: client,
              url: previewUrl,
              tempDir: tempDir,
              extension: 'm4a',
              minBytes: 20000,
            );
            if (filePath != null) {
              debugPrint('[Korko Mobile iTunes] Preview listo: $filePath');
              return filePath;
            }
          }
        }
      }
    } catch (e) {
      debugPrint('[Korko Mobile iTunes] Error: $e');
    }
    return null;
  }

  Future<String?> _fetchAudioMobile(
    String searchQuery, {
    required String title,
    required String artist,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 8);

    try {
      final fromProxy = await _fetchFromCustomProxy(
        client: client,
        title: title,
        artist: artist,
        searchQuery: searchQuery,
        tempDir: tempDir,
      );
      if (fromProxy != null) return fromProxy;

      final fromInvidious = await _fetchFromInvidious(
        client: client,
        searchQuery: searchQuery,
        tempDir: tempDir,
      );
      if (fromInvidious != null) return fromInvidious;

      final fallbackQuery = artist.isNotEmpty ? '$title $artist' : searchQuery;
      return await _fetchFallbackFromItunes(
        client: client,
        searchQuery: fallbackQuery,
        tempDir: tempDir,
      );
    } finally {
      client.close(force: true);
    }
  }
}