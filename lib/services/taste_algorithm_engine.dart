import '../models/song_item.dart';
import '../models/user_profile.dart';

class TasteAlgorithmEngine {
  final Map<String, double> _artistScores = {};
  final Set<String> _recentlySkippedIds = {};
  final Set<String> _completedSongIds = {};

  void recordTrackListeningEnd({
    required SongItem song,
    required double progressPercentage,
    required Duration totalListened,
  }) {
    final artistKey = song.artist.trim().toLowerCase();
    if (artistKey.isEmpty) return;

    if (progressPercentage < 0.15 &&
        totalListened < const Duration(seconds: 15)) {
      _recentlySkippedIds.add(song.id);
      _artistScores[artistKey] = (_artistScores[artistKey] ?? 0.0) - 2.5;
    } else if (progressPercentage >= 0.70) {
      _completedSongIds.add(song.id);
      _artistScores[artistKey] = (_artistScores[artistKey] ?? 0.0) + 1.5;
    }
  }

  double calculateSongScore(SongItem song, UserProfile profile) {
    var score = 0.0;
    final artistKey = song.artist.trim().toLowerCase();
    final titleLower = song.title.trim().toLowerCase();
    final albumLower = song.album.trim().toLowerCase();

    final boostArtists = profile.algorithmBoostArtists;
    final isBoostedArtist = boostArtists.any(
      (b) =>
          artistKey == b || artistKey.contains(b) || b.contains(artistKey),
    );
    if (isBoostedArtist) score += 5.0;

    for (final genre in profile.favoriteGenres) {
      final gLower = genre.trim().toLowerCase();
      if (gLower.isEmpty) continue;
      if (albumLower.contains(gLower) || titleLower.contains(gLower)) {
        score += 2.0;
      }
    }

    if (_recentlySkippedIds.contains(song.id)) {
      score -= 4.0;
    }
    if (_completedSongIds.contains(song.id)) {
      score += 1.0;
    }

    if (artistKey.isNotEmpty) {
      score += (_artistScores[artistKey] ?? 0.0);
    }

    return score;
  }

  List<SongItem> rankCatalog(List<SongItem> catalog, UserProfile profile) {
    if (catalog.isEmpty) return const [];

    final sorted = List<SongItem>.from(catalog);
    sorted.sort((a, b) {
      final scoreA = calculateSongScore(a, profile);
      final scoreB = calculateSongScore(b, profile);
      return scoreB.compareTo(scoreA);
    });

    return sorted;
  }
}