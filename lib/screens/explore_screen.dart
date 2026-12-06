import 'package:flutter/material.dart';
import '../models/song_item.dart';

class _MoodCategory {
  final String title;
  final String subtitle;
  final String query;
  final IconData icon;
  final Color color;

  const _MoodCategory({
    required this.title,
    required this.subtitle,
    required this.query,
    required this.icon,
    required this.color,
  });
}

const List<_MoodCategory> _kMoodCategories = [
  _MoodCategory(
    title: 'Reggaeton & Perreo',
    subtitle: 'Ritmos urbanos y club',
    query: 'reggaeton',
    icon: Icons.nightlife_rounded,
    color: Color(0xFFFF5500),
  ),
  _MoodCategory(
    title: 'Trap & Malianteo',
    subtitle: 'Bases pesadas y barras',
    query: 'trap',
    icon: Icons.graphic_eq_rounded,
    color: Color(0xFFAE52FF),
  ),
  _MoodCategory(
    title: 'Chill & Noche',
    subtitle: 'Para bajar revoluciones',
    query: 'chill',
    icon: Icons.nights_stay_rounded,
    color: Color(0xFF38BDF8),
  ),
  _MoodCategory(
    title: 'Electrónica & Bass',
    subtitle: 'Energía constante',
    query: 'electronic remix',
    icon: Icons.bolt_rounded,
    color: Color(0xFF22C55E),
  ),
  _MoodCategory(
    title: 'Hip Hop & Rap',
    subtitle: 'Beats clásicos y nuevos',
    query: 'hip hop rap',
    icon: Icons.mic_rounded,
    color: Color(0xFFF59E0B),
  ),
  _MoodCategory(
    title: 'Pop & Hits',
    subtitle: 'Lo más pegado del momento',
    query: 'pop hits',
    icon: Icons.auto_awesome_rounded,
    color: Color(0xFFEC4899),
  ),
];

class ExploreScreen extends StatelessWidget {
  final List<SongItem> songs;
  final bool enableGlass;
  final ValueChanged<String> onSelectMoodQuery;
  final ValueChanged<SongItem> onSelectSong;

  const ExploreScreen({
    super.key,
    required this.songs,
    required this.enableGlass,
    required this.onSelectMoodQuery,
    required this.onSelectSong,
  });

  Widget _buildMoodCard(_MoodCategory mood) {
    final radius = BorderRadius.circular(14);

    return Material(
      color: const Color(0xFF15151D),
      borderRadius: radius,
      child: InkWell(
        onTap: () => onSelectMoodQuery(mood.query),
        borderRadius: radius,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: mood.color.withValues(alpha: 0.28),
              width: 0.9,
            ),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                mood.color.withValues(alpha: 0.14),
                const Color(0xFF15151D),
              ],
            ),
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      color: mood.color.withValues(alpha: 0.18),
                    ),
                    child: Icon(mood.icon, color: mood.color, size: 17),
                  ),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: Colors.white38,
                  ),
                ],
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mood.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    mood.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeaturedTrackTile(SongItem song) {
    final radius = BorderRadius.circular(12);
    final hasCover = song.coverUrl.trim().isNotEmpty;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: const Color(0xFF14141C),
        borderRadius: radius,
        child: InkWell(
          onTap: () => onSelectSong(song),
          borderRadius: radius,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: Colors.white10, width: 0.8),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: hasCover
                        ? Image.network(
                            song.coverUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                _fallbackCover(song.accentGlow),
                          )
                        : _fallbackCover(song.accentGlow),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        song.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.play_arrow_rounded,
                  color: song.accentGlow,
                  size: 24,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _fallbackCover(Color glow) {
    return Container(
      color: glow.withValues(alpha: 0.18),
      alignment: Alignment.center,
      child: Icon(Icons.music_note_rounded, color: glow, size: 20),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spotlightSongs = songs.take(10).toList();
    final screenWidth = MediaQuery.sizeOf(context).width;
    final aspectRatio = screenWidth < 360 ? 1.08 : 1.24;

    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 155),
        children: [
          const Padding(
            padding: EdgeInsets.only(right: 110),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Explorar',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: -0.6,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Moods y temas del catálogo',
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
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _kMoodCategories.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: aspectRatio,
            ),
            itemBuilder: (_, index) => _buildMoodCard(_kMoodCategories[index]),
          ),
          const SizedBox(height: 22),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Seleccionados del catálogo',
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
          const SizedBox(height: 10),
          if (spotlightSongs.isEmpty)
            const Text(
              'Aún no hay temas cargados en el catálogo.',
              style: TextStyle(
                color: Colors.white54,
                fontSize: 13,
              ),
            )
          else
            ...spotlightSongs.map(_buildFeaturedTrackTile),
        ],
      ),
    );
  }
}