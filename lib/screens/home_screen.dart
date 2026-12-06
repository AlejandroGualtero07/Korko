import 'package:flutter/material.dart';
import '../models/song_item.dart';

class HomeScreen extends StatelessWidget {
  final List<SongItem> songs;
  final SongItem currentSong;
  final bool isPlaying;
  final bool enableGlass;
  final String userName;
  final ValueChanged<SongItem> onSelectSong;
  final void Function(SongItem song, List<SongItem> queue)?
      onSelectQueueSong;
  final ValueChanged<String>? onOpenSearchWithQuery;
  final VoidCallback? onOpenSearch;

  const HomeScreen({
    super.key,
    required this.songs,
    required this.currentSong,
    required this.isPlaying,
    required this.enableGlass,
    this.userName = '',
    required this.onSelectSong,
    this.onSelectQueueSong,
    this.onOpenSearchWithQuery,
    this.onOpenSearch,
  });

  String _greetingPrefix() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Buenos días';
    if (hour < 19) return 'Buenas tardes';
    return 'Buenas noches';
  }

  void _playSong(SongItem song, List<SongItem> queue) {
    if (onSelectQueueSong != null) {
      onSelectQueueSong!(song, queue);
    } else {
      onSelectSong(song);
    }
  }

  List<SongItem> _curatedSongs() {
    if (songs.isEmpty) return [currentSong];
    final nonGeneric = songs
        .where((s) => s.title.toLowerCase().trim() != 'top hits')
        .toList();
    return nonGeneric.isNotEmpty ? nonGeneric : songs;
  }

  List<_ArtistEntry> _extractTopArtists(List<SongItem> pool) {
    final seen = <String>{};
    final result = <_ArtistEntry>[];

    for (final song in pool) {
      final name = song.artist.trim();
      if (name.isEmpty) continue;
      final key = name.toLowerCase();
      if (seen.add(key)) {
        result.add(
          _ArtistEntry(
            name: name,
            coverUrl: song.coverUrl,
            sampleSong: song,
          ),
        );
      }
      if (result.length >= 10) break;
    }
    return result;
  }

  List<_MixEntry> _buildTopMixes(List<SongItem> pool) {
    final presets = [
      (
        title: 'Mix Urbano & Latin',
        subtitle: 'Reggaeton, perreo y calles · Selección Korko',
        query: 'urbano reggaeton',
      ),
      (
        title: 'Mix Noche & Synth',
        subtitle: 'Atmósfera nocturna, trap y electrónica',
        query: 'synthwave electronic night',
      ),
      (
        title: 'Mix Hits Globales',
        subtitle: 'Lo que más suena ahora mismo',
        query: 'global hits pop',
      ),
      (
        title: 'Mix Chill & Focus',
        subtitle: 'Para bajar revoluciones o concentrarte',
        query: 'chill lofi',
      ),
      (
        title: 'Mix Fiesta & Bass',
        subtitle: 'Subida de energía y beats pesados',
        query: 'party bass club',
      ),
    ];

    return List.generate(presets.length, (i) {
      final p = presets[i];
      final anchorSong = pool[i % pool.length];
      return _MixEntry(
        title: p.title,
        subtitle: p.subtitle,
        query: p.query,
        coverUrl: anchorSong.coverUrl,
        anchorSong: anchorSong,
      );
    });
  }

  Widget _buildHeader(Color accent) {
    final cleanName = userName.trim();

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _greetingPrefix(),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white60,
                    letterSpacing: -0.1,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  cleanName.isNotEmpty ? cleanName : 'Korko Music',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.7,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (onOpenSearch != null)
            Material(
              color: const Color(0xFF181820),
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: onOpenSearch,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Icon(
                    Icons.search_rounded,
                    color: accent,
                    size: 21,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQuickPicksGrid(List<SongItem> pool, Color accent) {
    final picks = pool.take(6).toList();
    if (picks.isEmpty) return const SizedBox.shrink();

    final rows = <Widget>[];
    for (var i = 0; i < picks.length; i += 2) {
      final left = picks[i];
      final right = i + 1 < picks.length ? picks[i + 1] : null;
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Expanded(child: _buildQuickTile(left, pool, accent)),
              const SizedBox(width: 8),
              Expanded(
                child: right != null
                    ? _buildQuickTile(right, pool, accent)
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Column(children: rows),
    );
  }

  Widget _buildQuickTile(SongItem song, List<SongItem> pool, Color accent) {
    final isCurrent = song.id == currentSong.id ||
        (song.title.toLowerCase() == currentSong.title.toLowerCase() &&
            song.artist.toLowerCase() == currentSong.artist.toLowerCase());

    return Material(
      color: isCurrent ? const Color(0xFF231814) : const Color(0xFF16161E),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => _playSong(song, pool),
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isCurrent ? accent.withValues(alpha: 0.6) : Colors.white10,
            ),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(10),
                ),
                child: Image.network(
                  song.coverUrl,
                  width: 52,
                  height: 52,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 52,
                    height: 52,
                    color: const Color(0xFF20202A),
                    child: const Icon(
                      Icons.music_note_rounded,
                      color: Colors.white38,
                      size: 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  song.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    color: isCurrent ? accent : Colors.white,
                  ),
                ),
              ),
              if (isCurrent && isPlaying)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Icon(
                    Icons.graphic_eq_rounded,
                    color: accent,
                    size: 16,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, {String? trailing}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: Colors.white,
            ),
          ),
          if (trailing != null)
            Text(
              trailing,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Colors.white38,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTrackTile(
    SongItem song,
    List<SongItem> pool,
    Color accent, {
    int? rank,
  }) {
    final isCurrent = song.id == currentSong.id ||
        (song.title.toLowerCase() == currentSong.title.toLowerCase() &&
            song.artist.toLowerCase() == currentSong.artist.toLowerCase());

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _playSong(song, pool),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          child: Row(
            children: [
              if (rank != null) ...[
                SizedBox(
                  width: 20,
                  child: Text(
                    '$rank',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: isCurrent ? accent : Colors.white38,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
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
              const SizedBox(width: 12),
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
              const SizedBox(width: 8),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFFF5500);
    final pool = _curatedSongs();
    final featuredSongs = pool.take(8).toList();
    final albumSongs = pool.skip(1).take(8).toList();
    final albumsList = albumSongs.isNotEmpty ? albumSongs : featuredSongs;
    final mixes = _buildTopMixes(pool);
    final topArtists = _extractTopArtists(pool);
    final trendingSongs = pool.take(6).toList();
    final recentSongs = pool.skip(2).take(6).toList();
    final listForRecent =
        recentSongs.isNotEmpty ? recentSongs : pool.take(5).toList();

    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(0, 8, 0, 155),
        children: [
          _buildHeader(accent),
          const SizedBox(height: 14),
          _buildQuickPicksGrid(pool, accent),
          const SizedBox(height: 20),
          _buildSectionTitle('Vuelve a escucharlo', trailing: 'Para ti'),
          const SizedBox(height: 10),
          SizedBox(
            height: 206,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              itemCount: featuredSongs.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final song = featuredSongs[index];
                return GestureDetector(
                  onTap: () => _playSong(song, pool),
                  child: SizedBox(
                    width: 152,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            song.coverUrl,
                            width: 152,
                            height: 152,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 152,
                              height: 152,
                              color: const Color(0xFF1D1D24),
                              child: const Icon(
                                Icons.music_note_rounded,
                                color: Colors.white38,
                                size: 36,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          song.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                            color: Colors.white,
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
                );
              },
            ),
          ),
          const SizedBox(height: 22),
          _buildSectionTitle('Mixes recomendados'),
          const SizedBox(height: 6),
          ...mixes.map((mix) {
            return Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  if (onOpenSearchWithQuery != null) {
                    onOpenSearchWithQuery!(mix.query);
                  } else {
                    _playSong(mix.anchorSong, pool);
                  }
                },
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          mix.coverUrl,
                          width: 46,
                          height: 46,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 46,
                            height: 46,
                            color: const Color(0xFF1D1D24),
                            child: const Icon(
                              Icons.queue_music_rounded,
                              color: Colors.white38,
                              size: 19,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              mix.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 1.5),
                            Text(
                              mix.subtitle,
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
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: Colors.white38,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 22),
          _buildSectionTitle('Álbumes y singles'),
          const SizedBox(height: 10),
          SizedBox(
            height: 196,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              itemCount: albumsList.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final item = albumsList[index];
                return GestureDetector(
                  onTap: () => _playSong(item, pool),
                  child: SizedBox(
                    width: 144,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            item.coverUrl,
                            width: 144,
                            height: 144,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 144,
                              height: 144,
                              color: const Color(0xFF1D1D24),
                              child: const Icon(
                                Icons.album_rounded,
                                color: Colors.white38,
                                size: 34,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          item.album.isNotEmpty ? item.album : item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 1.5),
                        Text(
                          item.artist,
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
                );
              },
            ),
          ),
          if (topArtists.isNotEmpty) ...[
            const SizedBox(height: 22),
            _buildSectionTitle('Artistas'),
            const SizedBox(height: 10),
            SizedBox(
              height: 104,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 18),
                itemCount: topArtists.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final artist = topArtists[index];
                  return GestureDetector(
                    onTap: () {
                      if (onOpenSearchWithQuery != null) {
                        onOpenSearchWithQuery!(artist.name);
                      } else {
                        _playSong(artist.sampleSong, pool);
                      }
                    },
                    child: SizedBox(
                      width: 76,
                      child: Column(
                        children: [
                          ClipOval(
                            child: Image.network(
                              artist.coverUrl,
                              width: 68,
                              height: 68,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 68,
                                height: 68,
                                color: const Color(0xFF1D1D24),
                                child: const Icon(
                                  Icons.person_rounded,
                                  color: Colors.white38,
                                  size: 28,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            artist.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 22),
          _buildSectionTitle('En tendencia', trailing: 'Top'),
          const SizedBox(height: 6),
          ...List.generate(
            trendingSongs.length,
            (i) => _buildTrackTile(trendingSongs[i], pool, accent, rank: i + 1),
          ),
          const SizedBox(height: 22),
          _buildSectionTitle('Recientes'),
          const SizedBox(height: 6),
          ...listForRecent.map((song) => _buildTrackTile(song, pool, accent)),
        ],
      ),
    );
  }
}

class _MixEntry {
  final String title;
  final String subtitle;
  final String query;
  final String coverUrl;
  final SongItem anchorSong;

  const _MixEntry({
    required this.title,
    required this.subtitle,
    required this.query,
    required this.coverUrl,
    required this.anchorSong,
  });
}

class _ArtistEntry {
  final String name;
  final String coverUrl;
  final SongItem sampleSong;

  const _ArtistEntry({
    required this.name,
    required this.coverUrl,
    required this.sampleSong,
  });
}