import 'package:flutter/material.dart';
import '../models/song_item.dart';

class PlayerScreen extends StatelessWidget {
  final SongItem song;
  final bool isPlaying;
  final bool isRepeatEnabled;
  final bool isShuffleEnabled;
  final bool isLiked;
  final double progress;
  final bool enableGlass;
  final ValueChanged<bool> onToggleGlass;
  final VoidCallback onTogglePlay;
  final VoidCallback onToggleRepeat;
  final VoidCallback onToggleShuffle;
  final VoidCallback onToggleLike;
  final VoidCallback onNext;
  final VoidCallback onPrevious;
  final ValueChanged<double> onSeek;

  const PlayerScreen({
    super.key,
    required this.song,
    required this.isPlaying,
    required this.isRepeatEnabled,
    required this.isShuffleEnabled,
    required this.isLiked,
    required this.progress,
    required this.enableGlass,
    required this.onToggleGlass,
    required this.onTogglePlay,
    required this.onToggleRepeat,
    required this.onToggleShuffle,
    required this.onToggleLike,
    required this.onNext,
    required this.onPrevious,
    required this.onSeek,
  });

  String _formatDuration(Duration d) {
    if (d.inMilliseconds <= 0) return '0:00';
    final minutes = d.inMinutes;
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFFF5500);
    final safeProgress = (progress.isNaN || progress.isInfinite)
        ? 0.0
        : progress.clamp(0.0, 1.0);
    final totalMs = song.duration.inMilliseconds > 0
        ? song.duration.inMilliseconds
        : 180000;
    final currentPos = Duration(milliseconds: (totalMs * safeProgress).round());
    final remainingPos =
        song.duration > currentPos ? song.duration - currentPos : Duration.zero;

    return SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 6, 22, 18),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.55),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.network(
                          song.coverUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: const Color(0xFF181822),
                            child: const Icon(
                              Icons.music_note_rounded,
                              color: Colors.white38,
                              size: 64,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                song.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                song.artist,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white60,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Material(
                          color: isLiked
                              ? accent.withValues(alpha: 0.18)
                              : const Color(0xFF191922),
                          borderRadius: BorderRadius.circular(99),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(99),
                            onTap: onToggleLike,
                            child: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isLiked
                                      ? accent.withValues(alpha: 0.6)
                                      : Colors.white12,
                                ),
                              ),
                              child: Icon(
                                isLiked
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                color: isLiked ? accent : Colors.white70,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 3.5,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 6,
                        ),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 14,
                        ),
                        activeTrackColor: Colors.white,
                        inactiveTrackColor: Colors.white24,
                        thumbColor: Colors.white,
                        overlayColor: Colors.white.withValues(alpha: 0.15),
                      ),
                      child: Slider(
                        value: safeProgress,
                        onChanged: onSeek,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatDuration(currentPos),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white54,
                            ),
                          ),
                          Text(
                            '-${_formatDuration(remainingPos)}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white54,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        IconButton(
                          onPressed: onToggleShuffle,
                          icon: Icon(
                            Icons.shuffle_rounded,
                            size: 22,
                            color: isShuffleEnabled ? accent : Colors.white54,
                          ),
                        ),
                        IconButton(
                          onPressed: onPrevious,
                          icon: const Icon(
                            Icons.skip_previous_rounded,
                            size: 34,
                            color: Colors.white,
                          ),
                        ),
                        Material(
                          color: Colors.white,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: onTogglePlay,
                            child: SizedBox(
                              width: 60,
                              height: 60,
                              child: Icon(
                                isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: const Color(0xFF0A0A10),
                                size: 32,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: onNext,
                          icon: const Icon(
                            Icons.skip_next_rounded,
                            size: 34,
                            color: Colors.white,
                          ),
                        ),
                        IconButton(
                          onPressed: onToggleRepeat,
                          icon: Icon(
                            Icons.repeat_rounded,
                            size: 22,
                            color: isRepeatEnabled ? accent : Colors.white54,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}