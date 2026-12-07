import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';


class YtDlpStreamService {
  const YtDlpStreamService();

  static const String tempPrefix = 'korko_track_';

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

  Future<String?> _fetchAudioMobile(
    String searchQuery, {
    required String title,
    required String artist,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 12);

    final instances = [
      'vid.puffyan.us',
      'invidious.nerdvpn.de',
      'inv.tux.pizza',
    ];

    for (final host in instances) {
      try {
        debugPrint('[Korko Mobile Invidious] Consultando en $host: $searchQuery');
        final searchUri = Uri.https(host, '/api/v1/search', {'q': searchQuery, 'type': 'video'});
        final req = await client.getUrl(searchUri).timeout(const Duration(seconds: 8));
        final res = await req.close().timeout(const Duration(seconds: 8));

        if (res.statusCode != 200) continue;
        final body = await res.transform(utf8.decoder).join();
        final decoded = jsonDecode(body);

        if (decoded is! List || decoded.isEmpty) continue;
        final videoId = decoded.first['videoId']?.toString();
        if (videoId == null || videoId.isEmpty) continue;

        final videoUri = Uri.https(host, '/api/v1/videos/$videoId');
        final vReq = await client.getUrl(videoUri).timeout(const Duration(seconds: 8));
        final vRes = await vReq.close().timeout(const Duration(seconds: 8));

        if (vRes.statusCode != 200) continue;
        final vBody = await vRes.transform(utf8.decoder).join();
        final vDecoded = jsonDecode(vBody);

        final adaptive = vDecoded['adaptiveFormats'] as List?;
        if (adaptive == null || adaptive.isEmpty) continue;

        String? streamUrl;
        for (final item in adaptive) {
          final type = item['type']?.toString() ?? '';
          if (type.contains('audio')) {
            streamUrl = item['url']?.toString();
            break;
          }
        }

        if (streamUrl != null && streamUrl.isNotEmpty) {
          final downloadReq = await client.getUrl(Uri.parse(streamUrl)).timeout(const Duration(seconds: 12));
          final downloadRes = await downloadReq.close().timeout(const Duration(seconds: 12));

          if (downloadRes.statusCode == 200) {
            final filePath = '${tempDir.path}/$tempPrefix${DateTime.now().millisecondsSinceEpoch}.m4a';
            final file = File(filePath);
            final sink = file.openWrite();
            await downloadRes.pipe(sink).timeout(const Duration(seconds: 30));
            await sink.flush();
            await sink.close();

            if (await file.exists() && await file.length() > 200000) {
              debugPrint('[Korko Mobile] Canción descargada exitosamente: $filePath');
              client.close(force: true);
              return filePath;
            }
          }
        }
      } catch (e) {
        debugPrint('[Korko Mobile] Falló intento en $host: $e');
      }
    }

    client.close(force: true);
    return null;
  }
}