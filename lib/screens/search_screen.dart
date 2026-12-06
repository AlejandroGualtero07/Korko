import 'dart:async';
import 'package:flutter/material.dart';
import '../models/song_item.dart';
import '../services/music_catalog_service.dart';

class SearchScreen extends StatefulWidget {
  final List<SongItem> songs;
  final SongItem currentSong;
  final bool isPlaying;
  final bool enableGlass;
  final String initialQuery;
  final ValueChanged<SongItem> onSelectSong;
  final void Function(SongItem song, List<SongItem> queue)?
      onSelectSongFromQueue;

  const SearchScreen({
    super.key,
    required this.songs,
    required this.currentSong,
    required this.isPlaying,
    required this.enableGlass,
    this.initialQuery = '',
    required this.onSelectSong,
    this.onSelectSongFromQueue,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final MusicCatalogService _catalogService = const MusicCatalogService();
  late final TextEditingController _controller;
  Timer? _debounce;

  List<SongItem> _results = const [];
  List<SongItem> _artistTracks = const [];
  String? _selectedArtist;
  bool _isSearching = false;
  bool _isLoadingArtist = false;
  String _lastExecutedQuery = '';

  static const List<String> _suggestions = [
    'Feid',
    'Anuel AA',
    'Ryan Castro',
    'The Weeknd',
    'Bad Bunny',
    'Synthwave',
  ];

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
    if (widget.initialQuery.trim().isNotEmpty) {
      unawaited(_runSearch(widget.initialQuery.trim()));
    }
  }

  @override
  void didUpdateWidget(covariant SearchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final incoming = widget.initialQuery.trim();
    if (incoming.isNotEmpty && incoming != oldWidget.initialQuery.trim()) {
      _selectedArtist = null;
      _controller.text = incoming;
      _controller.selection = TextSelection.fromPosition(
        TextPosition(offset: _controller.text.length),
      );
      unawaited(_runSearch(incoming));
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _results = const [];
        _selectedArtist = null;
        _artistTracks = const [];
        _isSearching = false;
        _lastExecutedQuery = '';
      });
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 350), () {
      unawaited(_runSearch(trimmed));
    });
  }

  Future<void> _runSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    setState(() {
      _selectedArtist = null;
      _isSearching = true;
      _lastExecutedQuery = trimmed;
    });

    final lower = trimmed.toLowerCase();
    final localMatches = widget.songs.where((s) {
      return s.title.toLowerCase().contains(lower) ||
          s.artist.toLowerCase().contains(lower) ||
          s.album.toLowerCase().contains(lower);
    }).toList();

    if (localMatches.isNotEmpty && mounted) {
      setState(() => _results = localMatches);
    }

    try {
      final remote = await _catalogService.searchSongs(trimmed, limit: 35);
      if (!mounted || _lastExecutedQuery != trimmed) return;

      if (remote.isNotEmpty) {
        setState(() {
          _results = remote;
          _isSearching = false;
        });
      } else {
        setState(() {
          if (localMatches.isEmpty) _results = const [];
          _isSearching = false;
        });
      }
    } catch (_) {
      if (!mounted || _lastExecutedQuery != trimmed) return;
      setState(() => _isSearching = false);
    }
  }

  Future<void> _openArtistProfile(String artistName) async {
    final cleanArtist = artistName.trim();
    if (cleanArtist.isEmpty) return;

    final immediateMatches = _results
        .where((s) => s.artist.toLowerCase().contains(cleanArtist.toLowerCase()))
        .toList();

    setState(() {
      _selectedArtist = cleanArtist;
      _artistTracks = immediateMatches;
      _isLoadingArtist = true;
    });

    try {
      final fetched = await _catalogService.searchByArtist(
        cleanArtist,
        limit: 60,
      );
      if (!mounted || _selectedArtist != cleanArtist) return;

      setState(() {
        if (fetched.isNotEmpty) {
          _artistTracks = fetched;
        }
        _isLoadingArtist = false;
      });
    } catch (_) {
      if (!mounted || _selectedArtist != cleanArtist) return;
      setState(() => _isLoadingArtist = false);
    }
  }

  void _playSong(SongItem song, {List<SongItem>? customQueue}) {
    final queue = customQueue ??
        (_selectedArtist != null && _artistTracks.isNotEmpty
            ? _artistTracks
            : _results);
    final queueCallback = widget.onSelectSongFromQueue;
    if (queueCallback != null && queue.isNotEmpty) {
      queueCallback(song, queue);
    } else {
      widget.onSelectSong(song);
    }
  }

  List<String> _extractMatchedArtists() {
    if (_results.isEmpty) return const [];
    final qLower = _controller.text.trim().toLowerCase();
    final seen = <String>{};
    final ordered = <String>[];

    for (final s in _results) {
      final artist = s.artist.trim();
      if (artist.isEmpty) continue;
      final key = artist.toLowerCase();
      if (seen.add(key)) {
        ordered.add(artist);
      }
      if (ordered.length >= 6) break;
    }

    if (qLower.isNotEmpty) {
      ordered.sort((a, b) {
        final aMatch = a.toLowerCase().contains(qLower) ? 0 : 1;
        final bMatch = b.toLowerCase().contains(qLower) ? 0 : 1;
        return aMatch.compareTo(bMatch);
      });
    }

    return ordered;
  }

  Widget _buildArtistView(Color accent) {
    final artist = _selectedArtist ?? 'Artista';
    final coverUrl =
        _artistTracks.isNotEmpty ? _artistTracks.first.coverUrl : '';

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 155),
      children: [
        Row(
          children: [
            Material(
              color: const Color(0xFF15151D),
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => setState(() {
                  _selectedArtist = null;
                  _artistTracks = const [];
                }),
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(
                    Icons.arrow_back_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Artista',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF15151D),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white10, width: 0.8),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: SizedBox(
                  width: 66,
                  height: 66,
                  child: coverUrl.isNotEmpty
                      ? Image.network(
                          coverUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _artistFallback(accent),
                        )
                      : _artistFallback(accent),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      artist,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${_artistTracks.length} canciones',
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 9),
                    if (_artistTracks.isNotEmpty)
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => _playSong(
                          _artistTracks.first,
                          customQueue: _artistTracks,
                        ),
                        icon: const Icon(Icons.play_arrow_rounded, size: 17),
                        label: const Text(
                          'Reproducir',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_isLoadingArtist && _artistTracks.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Center(
              child: CircularProgressIndicator(color: accent, strokeWidth: 2.2),
            ),
          )
        else if (_artistTracks.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Text(
              'No se encontraron canciones para este artista.',
              style: TextStyle(color: Colors.white54, fontSize: 13),
            ),
          )
        else
          ..._artistTracks.map(
            (song) => _buildSongTile(
              song,
              accent: accent,
              customQueue: _artistTracks,
              showArtistBadge: false,
            ),
          ),
      ],
    );
  }

  Widget _artistFallback(Color accent) {
    return Container(
      color: accent.withValues(alpha: 0.18),
      alignment: Alignment.center,
      child: Icon(Icons.person_rounded, color: accent, size: 28),
    );
  }

  Widget _buildSongTile(
    SongItem song, {
    required Color accent,
    List<SongItem>? customQueue,
    bool showArtistBadge = true,
  }) {
    final isCurrent = song.id == widget.currentSong.id ||
        (song.title.toLowerCase() == widget.currentSong.title.toLowerCase() &&
            song.artist.toLowerCase() == widget.currentSong.artist.toLowerCase());

    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Material(
        color: isCurrent ? const Color(0xFF201613) : const Color(0xFF14141C),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _playSong(song, customQueue: customQueue),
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
                if (showArtistBadge && song.artist.trim().isNotEmpty) ...[
                  const SizedBox(width: 6),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => _openArtistProfile(song.artist),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1C1C26),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: const Text(
                        'Artista',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 6),
                Icon(
                  isCurrent && widget.isPlaying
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
    if (_selectedArtist != null) {
      return SafeArea(
        bottom: false,
        child: _buildArtistView(accent),
      );
    }

    final hasQuery = _controller.text.trim().isNotEmpty;
    final matchedArtists = _extractMatchedArtists();

    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(0, 12, 0, 155),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(18, 0, 110, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Buscar',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.6,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Canciones o artistas',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white54,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF15151D),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: Colors.white12, width: 0.8),
              ),
              child: TextField(
                controller: _controller,
                onChanged: _onQueryChanged,
                onSubmitted: (v) {
                  _debounce?.cancel();
                  if (v.trim().isNotEmpty) {
                    unawaited(_runSearch(v.trim()));
                  }
                },
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  hintText: '¿Qué quieres escuchar?',
                  hintStyle: const TextStyle(
                    color: Colors.white38,
                    fontSize: 13.5,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: accent,
                    size: 20,
                  ),
                  suffixIcon: hasQuery
                      ? IconButton(
                          onPressed: () {
                            _debounce?.cancel();
                            _controller.clear();
                            setState(() {
                              _results = const [];
                              _isSearching = false;
                              _lastExecutedQuery = '';
                            });
                          },
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.white54,
                            size: 18,
                          ),
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              itemCount: _suggestions.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final chip = _suggestions[index];
                return InkWell(
                  borderRadius: BorderRadius.circular(99),
                  onTap: () {
                    _debounce?.cancel();
                    _controller.text = chip;
                    unawaited(_runSearch(chip));
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF15151D),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: Colors.white12, width: 0.8),
                    ),
                    child: Center(
                      child: Text(
                        chip,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          if (matchedArtists.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 18),
              child: Text(
                'Artistas',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white70,
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 18),
                itemCount: matchedArtists.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final artist = matchedArtists[index];
                  return InkWell(
                    borderRadius: BorderRadius.circular(99),
                    onTap: () => _openArtistProfile(artist),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF181822),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.35),
                          width: 0.8,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          artist,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (_isSearching && _results.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: accent,
                  ),
                ),
              ),
            )
          else if (!hasQuery)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Text(
                'Busca una canción o artista o toca una sugerencia.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: Colors.white54,
                ),
              ),
            )
          else if (_results.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 18, vertical: 20),
              child: Text(
                'No se encontraron resultados para esa búsqueda.',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white54,
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Column(
                children: _results
                    .map((song) => _buildSongTile(song, accent: accent))
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }
}