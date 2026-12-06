import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/user_profile.dart';

class SyncImportResult {
  final bool success;
  final String message;
  final ConnectedServiceStatus updatedStatus;

  const SyncImportResult({
    required this.success,
    required this.message,
    required this.updatedStatus,
  });
}

class ExternalMusicSyncService {
  const ExternalMusicSyncService();

  String _cleanToken(String raw) {
    final t = raw.trim();
    if (t.toLowerCase().startsWith('bearer ')) {
      return t.substring(7).trim();
    }
    return t;
  }

  String? _extractSpotifyPlaylistId(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;
    final uriMatch = RegExp(r'playlist/([a-zA-Z0-9]+)').firstMatch(trimmed);
    if (uriMatch != null) return uriMatch.group(1);
    final uriSchemeMatch =
        RegExp(r'spotify:playlist:([a-zA-Z0-9]+)').firstMatch(trimmed);
    if (uriSchemeMatch != null) return uriSchemeMatch.group(1);
    if (RegExp(r'^[a-zA-Z0-9]{15,}$').hasMatch(trimmed)) return trimmed;
    return null;
  }

  Future<SyncImportResult> syncSpotify({
    required ConnectedServiceStatus previous,
    required String accountLabel,
    required String tokenOrInput,
    required String playlistUrlOrId,
    required List<String> manualArtists,
  }) async {
    final cleanToken = _cleanToken(tokenOrInput);
    final playlistId = _extractSpotifyPlaylistId(playlistUrlOrId);

    final artistCounts = <String, int>{};
    var resolvedAccount =
        accountLabel.trim().isNotEmpty ? accountLabel.trim() : 'Spotify';
    var importedTracksCount = previous.importedLikesCount;
    var importedArtistsCount = previous.importedSubscriptionsCount;
    var fetchedFromApi = false;

    void addArtist(String? name, {int weight = 1}) {
      final clean = name?.trim() ?? '';
      if (clean.isEmpty) return;
      final key = clean.toLowerCase();
      artistCounts[key] = (artistCounts[key] ?? 0) + weight;
    }

    if (cleanToken.isNotEmpty) {
      final headers = {'Authorization': 'Bearer $cleanToken'};

      try {
        final meRes = await http
            .get(Uri.https('api.spotify.com', '/v1/me'), headers: headers)
            .timeout(const Duration(seconds: 10));
        if (meRes.statusCode == 200) {
          fetchedFromApi = true;
          final meJson = jsonDecode(meRes.body) as Map<String, dynamic>;
          final displayName = meJson['display_name']?.toString().trim();
          final id = meJson['id']?.toString().trim();
          if (displayName != null && displayName.isNotEmpty) {
            resolvedAccount = displayName;
          } else if (id != null && id.isNotEmpty) {
            resolvedAccount = id;
          }
        }
      } catch (_) {}

      try {
        final tracksRes = await http
            .get(
              Uri.https('api.spotify.com', '/v1/me/tracks', {'limit': '50'}),
              headers: headers,
            )
            .timeout(const Duration(seconds: 12));
        if (tracksRes.statusCode == 200) {
          fetchedFromApi = true;
          final body = jsonDecode(tracksRes.body) as Map<String, dynamic>;
          final total = (body['total'] as num?)?.toInt();
          final items = body['items'] as List<dynamic>? ?? const [];
          importedTracksCount = total ?? items.length;

          for (final rawItem in items) {
            if (rawItem is! Map<String, dynamic>) continue;
            final track = rawItem['track'] as Map<String, dynamic>?;
            if (track == null) continue;
            final artists = track['artists'] as List<dynamic>? ?? const [];
            for (var i = 0; i < artists.length; i++) {
              final aMap = artists[i] as Map<String, dynamic>?;
              final aName = aMap?['name']?.toString().trim() ?? '';
              if (aName.isNotEmpty) {
                addArtist(aName, weight: i == 0 ? 3 : 1);
              }
            }
          }
        }
      } catch (_) {}

      try {
        final followingRes = await http
            .get(
              Uri.https('api.spotify.com', '/v1/me/following', {
                'type': 'artist',
                'limit': '50',
              }),
              headers: headers,
            )
            .timeout(const Duration(seconds: 12));
        if (followingRes.statusCode == 200) {
          fetchedFromApi = true;
          final body = jsonDecode(followingRes.body) as Map<String, dynamic>;
          final artistsWrap = body['artists'] as Map<String, dynamic>?;
          final total = (artistsWrap?['total'] as num?)?.toInt();
          final items = artistsWrap?['items'] as List<dynamic>? ?? const [];
          importedArtistsCount = total ?? items.length;

          for (final rawArtist in items) {
            if (rawArtist is! Map<String, dynamic>) continue;
            addArtist(rawArtist['name']?.toString(), weight: 4);
          }
        }
      } catch (_) {}

      if (playlistId != null) {
        try {
          final plRes = await http
              .get(
                Uri.https(
                  'api.spotify.com',
                  '/v1/playlists/$playlistId/tracks',
                  {'limit': '50'},
                ),
                headers: headers,
              )
              .timeout(const Duration(seconds: 12));
          if (plRes.statusCode == 200) {
            fetchedFromApi = true;
            final body = jsonDecode(plRes.body) as Map<String, dynamic>;
            final items = body['items'] as List<dynamic>? ?? const [];
            if (importedTracksCount == 0) importedTracksCount = items.length;
            for (final rawItem in items) {
              if (rawItem is! Map<String, dynamic>) continue;
              final track = rawItem['track'] as Map<String, dynamic>?;
              if (track == null) continue;
              final artists = track['artists'] as List<dynamic>? ?? const [];
              for (var i = 0; i < artists.length; i++) {
                final aMap = artists[i] as Map<String, dynamic>?;
                final aName = aMap?['name']?.toString().trim() ?? '';
                if (aName.isNotEmpty) {
                  addArtist(aName, weight: i == 0 ? 2 : 1);
                }
              }
            }
          }
        } catch (_) {}
      }
    }

    for (final mArtist in manualArtists) {
      addArtist(mArtist, weight: 3);
    }

    final sortedEntries = artistCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final topArtistNames = sortedEntries.take(25).map((e) {
      final words = e.key.split(' ');
      return words
          .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
          .join(' ');
    }).toList();

    if (importedArtistsCount == 0 && topArtistNames.isNotEmpty) {
      importedArtistsCount = topArtistNames.length;
    }
    if (importedTracksCount == 0 && topArtistNames.isNotEmpty) {
      importedTracksCount = topArtistNames.length * 10;
    }

    final status = ConnectedServiceStatus(
      connected: true,
      accountLabel: resolvedAccount,
      importedLikesCount: importedTracksCount,
      importedSubscriptionsCount: importedArtistsCount,
      topArtists: topArtistNames,
      lastSyncedAt: DateTime.now(),
    );

    final msg = fetchedFromApi
        ? 'Spotify vinculado ($resolvedAccount): ${topArtistNames.length} artistas activos en el algoritmo.'
        : 'Spotify vinculado como "$resolvedAccount" con ${topArtistNames.length} artistas activos.';

    return SyncImportResult(
      success: true,
      message: msg,
      updatedStatus: status,
    );
  }

  Future<SyncImportResult> syncYouTubeMusic({
    required ConnectedServiceStatus previous,
    required String accountLabel,
    required String apiKeyOrToken,
    required String playlistOrChannelUrl,
    required List<String> manualArtists,
  }) async {
    final cleanUrl = playlistOrChannelUrl.trim();
    final artistCounts = <String, int>{};
    var resolvedAccount =
        accountLabel.trim().isNotEmpty ? accountLabel.trim() : 'YouTube Music';
    var importedTracksCount = previous.importedLikesCount;
    var importedSubsCount = previous.importedSubscriptionsCount;
    var fetchedFromSource = false;

    void addArtist(String? name, {int weight = 1}) {
      final clean = name?.trim() ?? '';
      if (clean.isEmpty) return;
      final lower = clean.toLowerCase();
      artistCounts[lower] = (artistCounts[lower] ?? 0) + weight;
    }

    if (cleanUrl.startsWith('http://') || cleanUrl.startsWith('https://')) {
      try {
        final proc = await Process.run(
          'yt-dlp',
          [
            '--flat-playlist',
            '--dump-json',
            '--no-warnings',
            '--playlist-end',
            '50',
            cleanUrl,
          ],
        ).timeout(const Duration(seconds: 20));

        if (proc.exitCode == 0) {
          final lines = (proc.stdout as String)
              .split('\n')
              .map((l) => l.trim())
              .where((l) => l.isNotEmpty);

          var count = 0;
          for (final line in lines) {
            try {
              final map = jsonDecode(line) as Map<String, dynamic>;
              final uploader = map['uploader']?.toString().trim() ??
                  map['channel']?.toString().trim() ??
                  map['artist']?.toString().trim() ??
                  '';
              if (uploader.isNotEmpty) {
                addArtist(uploader, weight: 2);
              }
              count++;
            } catch (_) {}
          }

          if (count > 0) {
            fetchedFromSource = true;
            importedTracksCount = count;
          }
        }
      } catch (_) {}
    }

    final cleanKey = apiKeyOrToken.trim();
    if (cleanKey.isNotEmpty && cleanUrl.contains('list=')) {
      final uri = Uri.tryParse(cleanUrl);
      final listId = uri?.queryParameters['list'];
      if (listId != null && listId.isNotEmpty) {
        try {
          final res = await http
              .get(
                Uri.https('www.googleapis.com', '/youtube/v3/playlistItems', {
                  'part': 'snippet',
                  'playlistId': listId,
                  'maxResults': '50',
                  'key': cleanKey,
                }),
              )
              .timeout(const Duration(seconds: 12));
          if (res.statusCode == 200) {
            fetchedFromSource = true;
            final json = jsonDecode(res.body) as Map<String, dynamic>;
            final pageInfo = json['pageInfo'] as Map<String, dynamic>?;
            final total = (pageInfo?['totalResults'] as num?)?.toInt();
            final items = json['items'] as List<dynamic>? ?? const [];
            if (total != null && total > 0) importedTracksCount = total;

            for (final item in items) {
              final snippet = (item as Map<String, dynamic>?)?['snippet']
                  as Map<String, dynamic>?;
              final channel =
                  snippet?['videoOwnerChannelTitle']?.toString().trim() ??
                      snippet?['channelTitle']?.toString().trim() ??
                      '';
              if (channel.isNotEmpty) addArtist(channel, weight: 2);
            }
          }
        } catch (_) {}
      }
    }

    for (final mArtist in manualArtists) {
      addArtist(mArtist, weight: 3);
    }

    final sortedEntries = artistCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final topArtistNames = sortedEntries.take(25).map((e) {
      final words = e.key.split(' ');
      return words
          .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
          .join(' ');
    }).toList();

    if (importedSubsCount == 0 && topArtistNames.isNotEmpty) {
      importedSubsCount = topArtistNames.length;
    }
    if (importedTracksCount == 0 && topArtistNames.isNotEmpty) {
      importedTracksCount = topArtistNames.length * 10;
    }

    final status = ConnectedServiceStatus(
      connected: true,
      accountLabel: resolvedAccount,
      importedLikesCount: importedTracksCount,
      importedSubscriptionsCount: importedSubsCount,
      topArtists: topArtistNames,
      lastSyncedAt: DateTime.now(),
    );

    final msg = fetchedFromSource
        ? 'YouTube Music vinculado ($resolvedAccount): ${topArtistNames.length} artistas activos en el algoritmo.'
        : 'YouTube Music vinculado como "$resolvedAccount" con ${topArtistNames.length} artistas activos.';

    return SyncImportResult(
      success: true,
      message: msg,
      updatedStatus: status,
    );
  }
}