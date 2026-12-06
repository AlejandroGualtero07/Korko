import 'package:flutter/material.dart';
import '../models/song_item.dart';

class PlayableStreamService {
  const PlayableStreamService();

  static const List<String> _remoteStreamCandidates = [
    'https://cdn.pixabay.com/audio/2022/05/27/audio_1808fbf07a.mp3',
    'https://cdn.pixabay.com/audio/2022/10/25/audio_946b0939c8.mp3',
    'https://cdn.pixabay.com/audio/2023/06/06/audio_8c1d8858b2.mp3',
    'https://ia800305.us.archive.org/16/items/testmp3testfile/mpthreetest.mp3',
  ];

  List<SongItem> getPlayableFallbackTracks() {
    return [
      SongItem(
        id: 'korko_stream_1',
        title: 'Night Drive Synth',
        artist: 'Korko Stream',
        album: 'Live Audio Feed',
        coverUrl: 'https://picsum.photos/seed/korko1/600',
        streamUrl: _remoteStreamCandidates.first,
        duration: const Duration(minutes: 2),
        accentGlow: const Color(0xFFFF5500),
        lyrics: const [
          'Streaming 100% remoto en Korko',
          'Sin archivos locales',
          'Audio continuo en Linux y Android',
        ],
      ),
      SongItem(
        id: 'korko_stream_2',
        title: 'Midnight Frequencies',
        artist: 'Korko Stream',
        album: 'Live Audio Feed',
        coverUrl: 'https://picsum.photos/seed/korko2/600',
        streamUrl: _remoteStreamCandidates[1],
        duration: const Duration(minutes: 2),
        accentGlow: const Color(0xFFAE52FF),
        lyrics: const [
          'Reproducción remota directa',
          'Korko Audio Engine',
        ],
      ),
    ];
  }
}