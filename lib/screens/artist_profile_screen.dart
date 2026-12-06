import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/song_item.dart';
import '../services/music_catalog_service.dart';

class ArtistProfileScreen extends StatefulWidget {
  final String artistName;
  final List<SongItem> initialSongs;
  final SongItem currentSong;
  final bool isPlaying;
  final bool enableGlass;
  final ValueChanged<SongItem> onSelectSong;

  const ArtistProfileScreen({
    super.key,
    required this.artistName,
    required this.initialSongs,
    required this.currentSong,
    required this.isPlaying,
    required this.enableGlass,
    required this.onSelectSong,
  });

  @override
  State<ArtistProfileScreen> createState() => _ArtistProfileScreenState();
}

class _ArtistProfileScreenState extends State<ArtistProfileScreen> {
  final MusicCatalogService _catalogService = const MusicCatalogService();
  late List<SongItem> _tracks;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tracks = widget.initialSongs;
    unawaited(_loadFullArtistCatalog());
  }

  Future<void> _loadFullArtistCatalog() async {
    setState(() => _isLoading = true);
    final loaded = await _catalogService.searchByArtist(
      widget.artistName,
      limit: 100,
    );
    if (!mounted) return;
    setState(() {
      if (loaded.isNotEmpty) {
        _tracks = loaded;
      }
      _isLoading = false;
    });
  }

  void _playSongAndClose(SongItem song) {
    Navigator.of(context).pop();
    widget.onSelectSong(song);
  }

  void _playRandomTrack() {
    if (_tracks.isEmpty) return;
    final pick = _tracks[Random().nextInt(_tracks.length)];
    _playSongAndClose(pick);
  }

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFFF5500);
    final heroCover = _tracks.isNotEmpty
        ? _tracks.first.coverUrl
        : widget.currentSong.coverUrl;
    final glowColor =
        _tracks.isNotEmpty ? _tracks.first.accentGlow : accent;

    return Scaffold(
      backgroundColor: const Color(0xFF09090E),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 320,
            pinned: true,
            backgroundColor: const Color(0xFF0B0B11),
            leading: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: CircleAvatar(
                backgroundColor: Colors.black.withValues(alpha: 0.5),
                child: IconButton(
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              title: Text(
                widget.artistName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                  shadows: [
                    Shadow(color: Colors.black, blurRadius: 16),
                  ],
                ),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    heroCover,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: const Color(0xFF1C1C24),
                    ),
                  ),
                  if (widget.enableGlass)
                    BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                      child: Container(
                        color: Colors.black.withValues(alpha: 0.2),
                      ),
                    ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          glowColor.withValues(alpha: 0.2),
                          const Color(0xFF09090E).withValues(alpha: 0.6),
                          const Color(0xFF09090E),
                        ],
                        stops: const [0.0, 0.6, 1.0],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isLoading
                        ? 'Cargando catálogo completo...'
                        : '${_tracks.length} canciones encontradas',
                    style: const TextStyle(
                      color: Colors.white60,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: accent,
                              foregroundColor: Colors.white,
                              elevation: 4,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: _tracks.isEmpty
                                ? null
                                : () => _playSongAndClose(_tracks.first),
                            icon: const Icon(Icons.play_arrow_rounded, size: 24),
                            label: const Text(
                              'Reproducir',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.08),
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.16),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: _tracks.isEmpty ? null : _playRandomTrack,
                            icon: const Icon(Icons.shuffle_rounded, size: 20),
                            label: const Text(
                              'Aleatorio',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Canciones populares',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isLoading && _tracks.isEmpty)
            const SliverFillRemaining(
              child: Center(
                child: CircularProgressIndicator(color: accent),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 50),
              sliver: SliverList.separated(
                itemCount: _tracks.length,
                separatorBuilder: (_, __) => Divider(
                  height: 1,
                  color: Colors.white.withValues(alpha: 0.07),
                ),
                itemBuilder: (context, index) {
                  final song = _tracks[index];
                  final isCurrent = widget.currentSong.id == song.id;

                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _playSongAndClose(song),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 26,
                            child: Text(
                              '${index + 1}',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: isCurrent ? accent : Colors.white38,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(
                              song.coverUrl,
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  song.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: isCurrent ? accent : Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  song.album,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: Colors.white54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            isCurrent && widget.isPlaying
                                ? Icons.graphic_eq_rounded
                                : Icons.play_arrow_rounded,
                            color: isCurrent ? accent : Colors.white38,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}