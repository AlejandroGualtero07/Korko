import 'package:flutter/material.dart';

class SongItem {
  final String id;
  final String title;
  final String artist;
  final String album;
  final String coverUrl;
  final String streamUrl;
  final Duration duration;
  final Color accentGlow;
  final List<String> lyrics;

  const SongItem({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.coverUrl,
    required this.streamUrl,
    required this.duration,
    required this.accentGlow,
    required this.lyrics,
  });
}

const List<SongItem> sampleSongs = [
  SongItem(
    id: '1',
    title: 'Midnight City',
    artist: 'M83',
    album: 'Hurry Up, We\'re Dreaming',
    coverUrl: 'https://picsum.photos/seed/korko1/500',
    streamUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3',
    duration: Duration(minutes: 6, seconds: 12),
    accentGlow: Color(0xFFFF5500),
    lyrics: [
      'Waiting in a car',
      'Waiting for a ride in the dark',
      'The night city grows',
      'Look and see her, I\'m so blind',
      'I can\'t find my way',
      'Home is where I want to be',
    ],
  ),
  SongItem(
    id: '2',
    title: 'Starboy Session',
    artist: 'Korko Synth Collective',
    album: 'Neon Nights Vol. 2',
    coverUrl: 'https://picsum.photos/seed/korko2/500',
    streamUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-2.mp3',
    duration: Duration(minutes: 5, seconds: 31),
    accentGlow: Color(0xFFAE52FF),
    lyrics: [
      'Lights low on the avenue',
      'Bassline humming through the glass',
      'Every shadow feels brand new',
      'Chasing echoes as they pass',
      'Stay inside the rhythm now',
      'Nothing else can pull us down',
    ],
  ),
  SongItem(
    id: '3',
    title: 'Golden Horizon',
    artist: 'Sierra & Waves',
    album: 'Late Drive EP',
    coverUrl: 'https://picsum.photos/seed/korko3/500',
    streamUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-3.mp3',
    duration: Duration(minutes: 5, seconds: 44),
    accentGlow: Color(0xFFFF9A00),
    lyrics: [
      'Windows down along the coast',
      'Warm breeze carries every sound',
      'Moments that we love the most',
      'Finally are being found',
      'Turn the volume up once more',
      'Open road and open door',
    ],
  ),
];