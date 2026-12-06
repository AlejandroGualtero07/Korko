import 'dart:convert';

class ConnectedServiceStatus {
  final bool connected;
  final String accountLabel;
  final int importedLikesCount;
  final int importedSubscriptionsCount;
  final List<String> topArtists;
  final DateTime? lastSyncedAt;

  const ConnectedServiceStatus({
    this.connected = false,
    this.accountLabel = '',
    this.importedLikesCount = 0,
    this.importedSubscriptionsCount = 0,
    this.topArtists = const [],
    this.lastSyncedAt,
  });

  ConnectedServiceStatus copyWith({
    bool? connected,
    String? accountLabel,
    int? importedLikesCount,
    int? importedSubscriptionsCount,
    List<String>? topArtists,
    DateTime? lastSyncedAt,
  }) {
    return ConnectedServiceStatus(
      connected: connected ?? this.connected,
      accountLabel: accountLabel ?? this.accountLabel,
      importedLikesCount: importedLikesCount ?? this.importedLikesCount,
      importedSubscriptionsCount:
          importedSubscriptionsCount ?? this.importedSubscriptionsCount,
      topArtists: topArtists ?? this.topArtists,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'connected': connected,
        'accountLabel': accountLabel,
        'importedLikesCount': importedLikesCount,
        'importedSubscriptionsCount': importedSubscriptionsCount,
        'topArtists': topArtists,
        'lastSyncedAt': lastSyncedAt?.toIso8601String(),
      };

  factory ConnectedServiceStatus.fromJson(Map<String, dynamic> map) {
    List<String> parseStringList(dynamic raw) {
      if (raw is! List) return const [];
      return raw
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }

    final rawSync = map['lastSyncedAt']?.toString();
    return ConnectedServiceStatus(
      connected: map['connected'] == true,
      accountLabel: map['accountLabel']?.toString() ?? '',
      importedLikesCount: map['importedLikesCount'] is int
          ? map['importedLikesCount'] as int
          : 0,
      importedSubscriptionsCount: map['importedSubscriptionsCount'] is int
          ? map['importedSubscriptionsCount'] as int
          : 0,
      topArtists: parseStringList(map['topArtists']),
      lastSyncedAt: rawSync != null ? DateTime.tryParse(rawSync) : null,
    );
  }
}

class UserProfile {
  final String displayName;
  final String bio;
  final String avatarPath;
  final List<String> favoriteGenres;
  final ConnectedServiceStatus spotify;
  final ConnectedServiceStatus youtubeMusic;
  final bool useSpotifyLikesForAlgorithm;
  final bool useYtMusicSubsForAlgorithm;
  final bool prioritizeFollowedArtists;

  const UserProfile({
    this.displayName = 'Oyente Korko',
    this.bio = 'Explorando sonidos y armando rotaciones a medida.',
    this.avatarPath = '',
    this.favoriteGenres = const ['Reggaeton', 'Trap', 'Urban', 'Dancehall'],
    this.spotify = const ConnectedServiceStatus(),
    this.youtubeMusic = const ConnectedServiceStatus(),
    this.useSpotifyLikesForAlgorithm = true,
    this.useYtMusicSubsForAlgorithm = true,
    this.prioritizeFollowedArtists = true,
  });

  List<String> get algorithmBoostArtists {
    final set = <String>{};
    if (spotify.connected && useSpotifyLikesForAlgorithm) {
      for (final a in spotify.topArtists) {
        set.add(a.trim().toLowerCase());
      }
    }
    if (youtubeMusic.connected && useYtMusicSubsForAlgorithm) {
      for (final a in youtubeMusic.topArtists) {
        set.add(a.trim().toLowerCase());
      }
    }
    return set.toList();
  }

  int get totalExternalSignals {
    var total = 0;
    if (spotify.connected && useSpotifyLikesForAlgorithm) {
      total += spotify.importedLikesCount + spotify.importedSubscriptionsCount;
    }
    if (youtubeMusic.connected && useYtMusicSubsForAlgorithm) {
      total +=
          youtubeMusic.importedLikesCount + youtubeMusic.importedSubscriptionsCount;
    }
    return total;
  }

  UserProfile copyWith({
    String? displayName,
    String? bio,
    String? avatarPath,
    List<String>? favoriteGenres,
    ConnectedServiceStatus? spotify,
    ConnectedServiceStatus? youtubeMusic,
    bool? useSpotifyLikesForAlgorithm,
    bool? useYtMusicSubsForAlgorithm,
    bool? prioritizeFollowedArtists,
  }) {
    return UserProfile(
      displayName: displayName ?? this.displayName,
      bio: bio ?? this.bio,
      avatarPath: avatarPath ?? this.avatarPath,
      favoriteGenres: favoriteGenres ?? this.favoriteGenres,
      spotify: spotify ?? this.spotify,
      youtubeMusic: youtubeMusic ?? this.youtubeMusic,
      useSpotifyLikesForAlgorithm:
          useSpotifyLikesForAlgorithm ?? this.useSpotifyLikesForAlgorithm,
      useYtMusicSubsForAlgorithm:
          useYtMusicSubsForAlgorithm ?? this.useYtMusicSubsForAlgorithm,
      prioritizeFollowedArtists:
          prioritizeFollowedArtists ?? this.prioritizeFollowedArtists,
    );
  }

  String toEncodedString() => jsonEncode({
        'displayName': displayName,
        'bio': bio,
        'avatarPath': avatarPath,
        'favoriteGenres': favoriteGenres,
        'spotify': spotify.toJson(),
        'youtubeMusic': youtubeMusic.toJson(),
        'useSpotifyLikesForAlgorithm': useSpotifyLikesForAlgorithm,
        'useYtMusicSubsForAlgorithm': useYtMusicSubsForAlgorithm,
        'prioritizeFollowedArtists': prioritizeFollowedArtists,
      });

  factory UserProfile.fromEncodedString(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return const UserProfile();
      final rawGenres = decoded['favoriteGenres'];
      final genresList = rawGenres is List
          ? rawGenres.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
          : const ['Reggaeton', 'Trap', 'Urban', 'Dancehall'];

      return UserProfile(
        displayName: decoded['displayName']?.toString().trim().isNotEmpty == true
            ? decoded['displayName'].toString().trim()
            : 'Oyente Korko',
        bio: decoded['bio']?.toString() ?? '',
        avatarPath: decoded['avatarPath']?.toString() ?? '',
        favoriteGenres: genresList,
        spotify: decoded['spotify'] is Map<String, dynamic>
            ? ConnectedServiceStatus.fromJson(
                decoded['spotify'] as Map<String, dynamic>,
              )
            : const ConnectedServiceStatus(),
        youtubeMusic: decoded['youtubeMusic'] is Map<String, dynamic>
            ? ConnectedServiceStatus.fromJson(
                decoded['youtubeMusic'] as Map<String, dynamic>,
              )
            : const ConnectedServiceStatus(),
        useSpotifyLikesForAlgorithm:
            decoded['useSpotifyLikesForAlgorithm'] != false,
        useYtMusicSubsForAlgorithm:
            decoded['useYtMusicSubsForAlgorithm'] != false,
        prioritizeFollowedArtists:
            decoded['prioritizeFollowedArtists'] != false,
      );
    } catch (_) {
      return const UserProfile();
    }
  }
}