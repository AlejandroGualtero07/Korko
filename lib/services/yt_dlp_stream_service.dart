import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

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

  Future<StreamManifest?> _getManifestWithFallback(
    YoutubeExplode yt,
    VideoId videoId,
  ) async {
    final clientSets = <List<YoutubeApiClient>>[
      [YoutubeApiClient.androidVr],
      [YoutubeApiClient.ios],
      [YoutubeApiClient.tv],
    ];

    for (final clients in clientSets) {
      try {
        final manifest = await yt.videos.streamsClient
            .getManifest(videoId, ytClients: clients)
            .timeout(const Duration(seconds: 12));
        if (manifest.audioOnly.isNotEmpty) {
          return manifest;
        }
      } catch (e) {
        debugPrint(
          '[Korko Audio Mobile] Intento manifest fallido ($clients): $e',
        );
      }
    }
    return null;
  }

  Future<String?> _fetchAudioMobile(
    String searchQuery, {
    required String title,
    required String artist,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final yt = YoutubeExplode();

    try {
      debugPrint('[Korko Audio Mobile] Buscando en YouTube: $searchQuery');
      final searchResult = await yt.search
          .search(searchQuery)
          .timeout(const Duration(seconds: 15));

      if (searchResult.isNotEmpty) {
        for (final video in searchResult.take(3)) {
          final manifest = await _getManifestWithFallback(yt, video.id);
          if (manifest != null && manifest.audioOnly.isNotEmpty) {
            final audioStreamInfo = manifest.audioOnly.withHighestBitrate();
            final stream = yt.videos.streamsClient.get(audioStreamInfo);

            final filePath =
                '${tempDir.path}/$tempPrefix${DateTime.now().millisecondsSinceEpoch}.${audioStreamInfo.container.name}';
            final file = File(filePath);
            final output = file.openWrite();

            await stream.pipe(output).timeout(const Duration(seconds: 40));
            await output.flush();
            await output.close();

            if (await file.exists() && await file.length() > 500000) {
              debugPrint('[Korko Audio Mobile] Canción completa lista: $filePath');
              return filePath;
            }
          }
        }
      }
    } catch (e) {
      debugPrint('[Korko Audio Mobile] Error obteniendo audio YT: $e');
    } finally {
      yt.close();
    }

    return null;
  }
}