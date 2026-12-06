import 'package:flutter/material.dart';
import '../models/song_item.dart';

class LibraryScreen extends StatelessWidget {
  final List<SongItem> songs;
  final List<SongItem> favoriteSongs;
  final SongItem currentSong;
  final bool isPlaying;
  final bool enableGlass;
  final bool Function(SongItem song) isSongLiked;
  final ValueChanged<SongItem> onToggleLike;
  final ValueChanged<SongItem> onSelectSong;
  final void Function(SongItem song, List<SongItem> queue)?
      onSelectQueueSong;

  const LibraryScreen({
    super.key,
    required this.songs,
    required this.favoriteSongs,
    required this.currentSong,
    required this.isPlaying,
    required this.enableGlass,
    required this.isSongLiked,
    required this.onToggleLike,
    required this.onSelectSong,
    this.onSelectQueueSong,
  });

  void _playFromQueue(SongItem song, List<SongItem> queue) {
    if (onSelectQueueSong != null) {
      onSelectQueueSong!(song, queue);
    } else {
      onSelectSong(song);
    }
  }

  Widget _buildLikedBanner(Color accent) {
    final count = favoriteSongs.length;

    return Material(
      color: const Color(0xFF171316),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: count > 0
            ? () => _playFromQueue(favoriteSongs.first, favoriteSongs)
            : null,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: accent.withValues(alpha: 0.30),
              width: 0.9,
            ),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                accent.withValues(alpha: 0.16),
                const Color(0xFF15151D),
              ],
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.favorite_rounded,
                  color: accent,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Me Gusta',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      count == 0
                          ? 'Aún no guardas favoritos'
                          : '$count ${count == 1 ? 'canción guardada' : 'canciones guardadas'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Colors.white60,
                      ),
                    ),
                  ],
                ),
              ),
              if (count > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                      SizedBox(width: 2),
                      Text(
                        'Todo',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSongRow(
    SongItem song,
    List<SongItem> queue,
    Color accent,
  ) {
    final liked = isSongLiked(song);
    final isCurrent = song.id == currentSong.id ||
        (song.title.toLowerCase() == currentSong.title.toLowerCase() &&
            song.artist.toLowerCase() == currentSong.artist.toLowerCase());

    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Material(
        color: isCurrent ? const Color(0xFF201613) : const Color(0xFF14141C),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _playFromQueue(song, queue),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isCurrent
                    ? accent.withValues(alpha: 0.45)
                    : Colors.white10,
                width: 0.8,
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    song.coverUrl,
                    width: 46,
                    height: 46,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 46,
                      height: 46,
                      color: const Color(0xFF1D1D24),
                      child: const Icon(
                        Icons.music_note_rounded,
                        color: Colors.white38,
                        size: 19,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                          color: isCurrent ? accent : Colors.white,
                        ),
                      ),
                      const SizedBox(height: 1.5),
                      Text(
                        song.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Colors.white54,
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onToggleLike(song),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Icon(
                      liked
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: liked ? accent : Colors.white38,
                      size: 19,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  isCurrent && isPlaying
                      ? Icons.graphic_eq_rounded
                      : Icons.play_arrow_rounded,
                  color: isCurrent ? accent : Colors.white38,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFFF5500);
    final curated = songs
        .where((s) => s.title.toLowerCase().trim() != 'top hits')
        .toList();
    final catalogPool = curated.isNotEmpty ? curated : songs;
    final featuredCatalog = catalogPool.take(10).toList();

    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 155),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 110),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Biblioteca',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.6,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  favoriteSongs.isEmpty
                      ? 'Tus favoritos y catálogo'
                      : '${favoriteSongs.length} ${favoriteSongs.length == 1 ? 'favorito' : 'favoritos'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.white54,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildLikedBanner(accent),
          if (favoriteSongs.isNotEmpty) ...[
            const SizedBox(height: 18),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Guardados',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'Me Gusta',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white38,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...favoriteSongs.map(
              (song) => _buildSongRow(song, favoriteSongs, accent),
            ),
          ] else ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF14141C),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white10, width: 0.8),
              ),
              child: const Text(
                'Toca el corazón en cualquier canción o en el reproductor para armar tu lista de Me Gusta.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.35,
                  color: Colors.white54,
                ),
              ),
            ),
          ],
          const SizedBox(height: 22),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Explorar catálogo',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: Colors.white,
                ),
              ),
              Text(
                'Catálogo',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white38,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...featuredCatalog.map(
            (song) => _buildSongRow(song, catalogPool, accent),
          ),
        ],
      ),
    );
  }
}