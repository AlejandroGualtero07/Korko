import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_media_kit/just_audio_media_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models/song_item.dart';
import 'models/user_profile.dart';
import 'screens/explore_screen.dart';
import 'screens/home_screen.dart';
import 'screens/library_screen.dart';
import 'screens/player_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/search_screen.dart';
import 'services/music_catalog_service.dart' hide sampleSongs;
import 'services/taste_algorithm_engine.dart';
import 'services/yt_dlp_stream_service.dart';
import 'widgets/glass_nav_bar.dart';
import 'widgets/mini_player_bar.dart';

String _buildSongKey(String title, String artist) =>
    '${title.trim().toLowerCase()}|${artist.trim().toLowerCase()}';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isLinux) {
    JustAudioMediaKit.ensureInitialized(linux: true);
  }

  bool savedGlass = false;
  int savedSongIndex = 0;
  final Map<String, SongItem> savedLikedSongs = {};
  SongItem? savedLastSong;
  UserProfile savedProfile = const UserProfile();

  try {
    final prefs = await SharedPreferences.getInstance();

    final rawGlass = prefs.get('korko_enable_glass');
    if (rawGlass is bool) {
      savedGlass = rawGlass;
    }

    final rawIndex = prefs.get('korko_last_song_index');
    if (rawIndex is int) {
      savedSongIndex = rawIndex;
    }

    final rawProfile = prefs.get('korko_user_profile_v1');
    if (rawProfile is String && rawProfile.isNotEmpty) {
      savedProfile = UserProfile.fromEncodedString(rawProfile);
    }

    final rawFavList = prefs.get('korko_favorite_songs_v2');
    if (rawFavList is List) {
      for (final entry in rawFavList) {
        if (entry is! String || entry.isEmpty) continue;
        try {
          final map = jsonDecode(entry);
          if (map is! Map<String, dynamic>) continue;
          final title = map['title']?.toString().trim() ?? '';
          final artist = map['artist']?.toString().trim() ?? '';
          if (title.isEmpty) continue;
          final key = _buildSongKey(title, artist);
          savedLikedSongs[key] = SongItem(
            id: map['id']?.toString() ?? 'fav_$key',
            title: title,
            artist: artist,
            album: map['album']?.toString() ?? 'Single',
            coverUrl: map['coverUrl']?.toString() ?? '',
            streamUrl: map['streamUrl']?.toString() ?? '',
            duration: Duration(
              milliseconds:
                  map['durationMs'] is int ? map['durationMs'] as int : 180000,
            ),
            accentGlow: Color(
              map['accentGlow'] is int
                  ? map['accentGlow'] as int
                  : 0xFFFF5500,
            ),
            lyrics: const [],
          );
        } catch (_) {}
      }
    }

    final rawLastSong = prefs.get('korko_last_song_json_v1');
    if (rawLastSong is String && rawLastSong.isNotEmpty) {
      final decoded = jsonDecode(rawLastSong);
      if (decoded is Map<String, dynamic>) {
        final title = decoded['title']?.toString() ?? '';
        final artist = decoded['artist']?.toString() ?? '';
        if (title.isNotEmpty) {
          savedLastSong = SongItem(
            id: decoded['id']?.toString() ?? 'restored_0',
            title: title,
            artist: artist,
            album: decoded['album']?.toString() ?? 'Single',
            coverUrl: decoded['coverUrl']?.toString() ?? '',
            streamUrl: decoded['streamUrl']?.toString() ?? '',
            duration: Duration(
              milliseconds: decoded['durationMs'] is int
                  ? decoded['durationMs'] as int
                  : 180000,
            ),
            accentGlow: Color(
              decoded['accentGlow'] is int
                  ? decoded['accentGlow'] as int
                  : 0xFFFF5500,
            ),
            lyrics: const [],
          );
        }
      }
    }
  } catch (_) {}

  runApp(
    KorkoApp(
      initialGlass: savedGlass,
      initialSongIndex: savedSongIndex,
      initialLikedSongs: savedLikedSongs.values.toList(),
      initialLastSong: savedLastSong,
      initialProfile: savedProfile,
    ),
  );
}

class KorkoApp extends StatefulWidget {
  final bool initialGlass;
  final int initialSongIndex;
  final List<SongItem> initialLikedSongs;
  final SongItem? initialLastSong;
  final UserProfile initialProfile;
  final String userName;

  const KorkoApp({
    super.key,
    this.initialGlass = false,
    this.initialSongIndex = 0,
    this.initialLikedSongs = const [],
    this.initialLastSong,
    this.initialProfile = const UserProfile(),
    this.userName = '',
  });

  @override
  State<KorkoApp> createState() => _KorkoAppState();
}

class _KorkoAppState extends State<KorkoApp> {
  late bool enableLiquidGlass;
  UserProfile currentProfile = const UserProfile();

  @override
  void initState() {
    super.initState();
    enableLiquidGlass = widget.initialGlass;
    currentProfile = widget.initialProfile;
  }

  Future<void> _setGlass(bool value) async {
    setState(() => enableLiquidGlass = value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('korko_enable_glass', value);
    } catch (_) {}
  }

  Future<void> _saveProfile(UserProfile updated) async {
    setState(() => currentProfile = updated);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'korko_user_profile_v1',
        updated.toEncodedString(),
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final effectiveName = widget.userName.trim().isNotEmpty
        ? widget.userName.trim()
        : currentProfile.displayName;

    return MaterialApp(
      title: 'Korko',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0A0A10),
        colorScheme: const ColorScheme.dark(
          surface: Color(0xFF121212),
          primary: Color(0xFFFF5500),
          secondary: Color(0xFFAE52FF),
        ),
      ),
      home: MainScreen(
        enableGlass: enableLiquidGlass,
        initialSongIndex: widget.initialSongIndex,
        initialLikedSongs: widget.initialLikedSongs,
        initialLastSong: widget.initialLastSong,
        profile: currentProfile,
        userName: effectiveName,
        onToggleGlass: _setGlass,
        onSaveProfile: _saveProfile,
      ),
    );
  }
}

class MainScreen extends StatefulWidget {
  final bool enableGlass;
  final int initialSongIndex;
  final List<SongItem> initialLikedSongs;
  final SongItem? initialLastSong;
  final UserProfile profile;
  final String userName;
  final ValueChanged<bool> onToggleGlass;
  final ValueChanged<UserProfile> onSaveProfile;

  const MainScreen({
    super.key,
    required this.enableGlass,
    this.initialSongIndex = 0,
    this.initialLikedSongs = const [],
    this.initialLastSong,
    this.profile = const UserProfile(),
    this.userName = '',
    required this.onToggleGlass,
    required this.onSaveProfile,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final AudioPlayer _player = AudioPlayer();
  final MusicCatalogService _catalogService = const MusicCatalogService();
  final YtDlpStreamService _ytDlpService = const YtDlpStreamService();
  final TasteAlgorithmEngine _tasteEngine = TasteAlgorithmEngine();
  final Random _random = Random();

  Process? _linuxAudioProc;
  bool _manualStopLinux = false;
  String? _lastLinuxFilePath;
  Duration _linuxStartOffset = Duration.zero;

  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration?>? _durationSub;
  StreamSubscription<PlayerState>? _playerStateSub;
  Timer? _clockTimer;

  List<SongItem> _catalogSongs = List<SongItem>.from(sampleSongs);
  List<SongItem> _queue = List<SongItem>.from(sampleSongs);
  final Set<String> _favoriteKeys = {};
  final Map<String, SongItem> _knownLikedSongs = {};
  int _navIndex = 0;
  bool _showFullPlayer = false;
  bool _showProfile = false;
  String _searchSeedQuery = '';
  int _songIndex = 0;
  SongItem? _overrideSong;
  bool _isPlaying = false;
  bool _isRepeatEnabled = false;
  bool _isShuffleEnabled = false;
  bool _isLoadingAudio = false;
  bool _isExpandingArtistQueue = false;
  int _loadToken = 0;
  double _progress = 0.0;
  Duration _totalDuration = sampleSongs.first.duration;

  Duration _currentPos = Duration.zero;
  Duration _lastSeenStreamPos = Duration.zero;

  SongItem get _currentSong {
    final base = _overrideSong ??
        (_queue.isEmpty
            ? sampleSongs.first
            : _queue[_songIndex.clamp(0, _queue.length - 1)]);
    return SongItem(
      id: base.id,
      title: base.title,
      artist: base.artist,
      album: base.album,
      coverUrl: base.coverUrl,
      streamUrl: base.streamUrl,
      duration: _totalDuration,
      accentGlow: base.accentGlow,
      lyrics: const [],
    );
  }

  String _songKey(SongItem song) => _buildSongKey(song.title, song.artist);

  bool _isSongLiked(SongItem song) => _favoriteKeys.contains(_songKey(song));

  Future<void> _stopLinuxAudio({bool manual = true}) async {
    _manualStopLinux = manual;
    final proc = _linuxAudioProc;
    _linuxAudioProc = null;
    if (proc != null) {
      try {
        proc.kill(ProcessSignal.sigterm);
        await proc.exitCode.timeout(
          const Duration(milliseconds: 250),
          onTimeout: () {
            proc.kill(ProcessSignal.sigkill);
            return -1;
          },
        );
      } catch (_) {}
    }
  }

  Future<void> _playLinuxFile(
    String filePath, {
    Duration startAt = Duration.zero,
  }) async {
    await _stopLinuxAudio(manual: true);
    _manualStopLinux = false;
    _lastLinuxFilePath = filePath;
    _linuxStartOffset = startAt;
    _currentPos = startAt;

    final startSeconds = max(0, startAt.inSeconds);
    final args = <String>[
      '--no-video',
      '--cache=no',
      '--demuxer-lavf-o=cache=no',
      '--really-quiet',
      if (startSeconds > 0) '--start=$startSeconds',
      filePath,
    ];

    final proc = await Process.start('/usr/bin/mpv', args);
    _linuxAudioProc = proc;
    if (!mounted) return;
    setState(() {
      _isPlaying = true;
      _isLoadingAudio = false;
    });

    unawaited(proc.exitCode.then((exitCode) {
      if (!mounted) return;
      if (!identical(_linuxAudioProc, proc)) return;
      _linuxAudioProc = null;
      setState(() => _isPlaying = false);

      if (_manualStopLinux || _isLoadingAudio) return;
      if (exitCode == 0) {
        _recordCurrentListeningProgress(forceCompleted: true);
        if (_isRepeatEnabled) {
          unawaited(_replayCurrentSong());
        } else {
          unawaited(_playNextSong(autoPlay: true));
        }
      }
    }));
  }

  void _recordCurrentListeningProgress({bool forceCompleted = false}) {
    final song = _currentSong;
    if (song.title.isEmpty) return;
    final effectiveProg = forceCompleted ? 1.0 : _progress;
    final effectiveListened =
        forceCompleted && _currentPos == Duration.zero
            ? _totalDuration
            : _currentPos;

    _tasteEngine.recordTrackListeningEnd(
      song: song,
      progressPercentage: effectiveProg,
      totalListened: effectiveListened,
    );
  }

  List<SongItem> _applyTasteAlgorithm(
    List<SongItem> input, {
    UserProfile? overrideProfile,
  }) {
    if (input.isEmpty) return const [];
    final activeProfile = overrideProfile ?? widget.profile;
    if (!activeProfile.prioritizeFollowedArtists) {
      return List<SongItem>.from(input);
    }
    return _tasteEngine.rankCatalog(input, activeProfile);
  }

  Future<void> _applyUpdatedProfile(UserProfile updatedProfile) async {
    widget.onSaveProfile(updatedProfile);
    if (!mounted) return;

    final rankedCatalog = _applyTasteAlgorithm(
      _catalogSongs,
      overrideProfile: updatedProfile,
    );
    final rankedQueue = _applyTasteAlgorithm(
      _queue,
      overrideProfile: updatedProfile,
    );

    setState(() {
      if (rankedCatalog.isNotEmpty) {
        _catalogSongs = List<SongItem>.from(rankedCatalog);
      }
      if (rankedQueue.isNotEmpty) {
        final currentKey = _songKey(_currentSong);
        _queue = List<SongItem>.from(rankedQueue);
        final foundIdx = _queue.indexWhere((s) => _songKey(s) == currentKey);
        if (foundIdx != -1) {
          _songIndex = foundIdx;
        } else {
          _songIndex = _songIndex.clamp(0, _queue.length - 1);
        }
      }
    });
  }

  List<SongItem> _buildFavoriteSongs() {
    if (_favoriteKeys.isEmpty) return const [];
    final seen = <String>{};
    final result = <SongItem>[];

    for (final s in _knownLikedSongs.values) {
      final key = _songKey(s);
      if (_favoriteKeys.contains(key) && seen.add(key)) {
        result.add(s);
      }
    }

    for (final s in [..._catalogSongs, ..._queue]) {
      final key = _songKey(s);
      if (_favoriteKeys.contains(key) && seen.add(key)) {
        result.add(s);
      }
    }

    return result;
  }

  void _applyClockUpdate(Duration nextPos) {
    if (!mounted) return;
    final durFromPlayer = Platform.isLinux ? null : _player.duration;
    final effectiveDuration =
        (durFromPlayer != null && durFromPlayer > Duration.zero)
            ? durFromPlayer
            : (_totalDuration > Duration.zero
                ? _totalDuration
                : const Duration(minutes: 3));
    final totalMs = effectiveDuration.inMilliseconds;
    if (totalMs <= 0) return;

    final clampedMs = nextPos.inMilliseconds.clamp(0, totalMs);
    final clampedPos = Duration(milliseconds: clampedMs);
    final nextProgress = (clampedMs / totalMs).clamp(0.0, 1.0);

    if (clampedPos != _currentPos ||
        (nextProgress - _progress).abs() >= 0.001 ||
        effectiveDuration != _totalDuration) {
      setState(() {
        _currentPos = clampedPos;
        _totalDuration = effectiveDuration;
        _progress = nextProgress;
      });
    }
  }

  void _startClockTimer() {
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted) return;
      final active = _isPlaying || (!Platform.isLinux && _player.playing);
      if (!active || _isLoadingAudio) return;

      if (!Platform.isLinux) {
        final streamPos = _player.position;
        if (streamPos > _lastSeenStreamPos &&
            (streamPos - _currentPos).abs() >
                const Duration(milliseconds: 120)) {
          _lastSeenStreamPos = streamPos;
          _applyClockUpdate(streamPos);
          return;
        }
      }
      _applyClockUpdate(_currentPos + const Duration(milliseconds: 250));
    });
  }

  @override
  void initState() {
    super.initState();
    for (final s in widget.initialLikedSongs) {
      final key = _songKey(s);
      _favoriteKeys.add(key);
      _knownLikedSongs[key] = s;
    }

    _catalogSongs = _applyTasteAlgorithm(sampleSongs);
    _queue = List<SongItem>.from(_catalogSongs);

    if (widget.initialLastSong != null &&
        widget.initialLastSong!.title.isNotEmpty) {
      _overrideSong = widget.initialLastSong;
      _totalDuration = widget.initialLastSong!.duration > Duration.zero
          ? widget.initialLastSong!.duration
          : const Duration(minutes: 3);
    } else {
      _songIndex = widget.initialSongIndex.clamp(0, _queue.length - 1);
      final initial = _queue[_songIndex];
      _totalDuration = initial.duration > Duration.zero
          ? initial.duration
          : const Duration(minutes: 3);
    }

    if (!Platform.isLinux) {
      _initAudioListeners();
    }
    _startClockTimer();
    _bootstrapCatalog();
    unawaited(_ytDlpService.cleanupTempFiles());
  }

  Future<void> _persistFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encodedList = <String>[];
      for (final key in _favoriteKeys) {
        final song = _knownLikedSongs[key];
        if (song == null) continue;
        encodedList.add(
          jsonEncode({
            'id': song.id,
            'title': song.title,
            'artist': song.artist,
            'album': song.album,
            'coverUrl': song.coverUrl,
            'streamUrl': song.streamUrl,
            'durationMs': song.duration.inMilliseconds,
            'accentGlow': song.accentGlow.toARGB32(),
          }),
        );
      }
      await prefs.setStringList('korko_favorite_songs_v2', encodedList);
    } catch (e) {
      debugPrint('[Korko] Error guardando favoritos: $e');
    }
  }

  Future<void> _toggleLike(SongItem song) async {
    final key = _songKey(song);
    setState(() {
      if (_favoriteKeys.contains(key)) {
        _favoriteKeys.remove(key);
        _knownLikedSongs.remove(key);
      } else {
        _favoriteKeys.add(key);
        _knownLikedSongs[key] = song;
      }
    });
    await _persistFavorites();
  }

  Future<void> _bootstrapCatalog() async {
    try {
      final loaded = await _catalogService.fetchInitialSongs();
      if (!mounted || loaded.isEmpty) return;
      final ranked = _applyTasteAlgorithm(loaded);
      setState(() {
        _catalogSongs = ranked;
        if (_overrideSong == null) {
          _queue = List<SongItem>.from(ranked);
          _songIndex = _songIndex.clamp(0, _queue.length - 1);
          if (_queue[_songIndex].duration > Duration.zero) {
            _totalDuration = _queue[_songIndex].duration;
          }
        } else {
          _queue = [
            _overrideSong!,
            ...ranked.where((s) => s.id != _overrideSong!.id),
          ];
          _songIndex = 0;
        }
      });
    } catch (_) {}
  }

  Future<void> _persistCurrentSongState(SongItem song, int index) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('korko_last_song_index', index);

      final songMap = {
        'id': song.id,
        'title': song.title,
        'artist': song.artist,
        'album': song.album,
        'coverUrl': song.coverUrl,
        'streamUrl': song.streamUrl,
        'durationMs': _totalDuration.inMilliseconds,
        'accentGlow': song.accentGlow.toARGB32(),
      };
      await prefs.setString('korko_last_song_json_v1', jsonEncode(songMap));
    } catch (_) {}
  }

  Future<void> _toggleRepeat() async {
    final next = !_isRepeatEnabled;
    setState(() => _isRepeatEnabled = next);
    if (!Platform.isLinux) {
      try {
        await _player.setLoopMode(next ? LoopMode.one : LoopMode.off);
      } catch (_) {}
    }
  }

  void _toggleShuffle() {
    setState(() => _isShuffleEnabled = !_isShuffleEnabled);
  }

  void _initAudioListeners() {
    _durationSub = _player.durationStream.listen((dur) {
      if (!mounted) return;
      if (dur != null && dur > Duration.zero) {
        setState(() => _totalDuration = dur);
        _applyClockUpdate(_currentPos);
      }
    });

    _positionSub = _player.positionStream.listen((pos) {
      if (!mounted) return;
      if (pos > _lastSeenStreamPos) {
        _lastSeenStreamPos = pos;
        _applyClockUpdate(pos);
      }
    });

    _playerStateSub = _player.playerStateStream.listen((state) {
      if (!mounted) return;
      setState(() {
        _isPlaying = state.playing;
        if (state.playing) {
          _isLoadingAudio = false;
        }
      });

      if (state.processingState == ProcessingState.completed) {
        _recordCurrentListeningProgress(forceCompleted: true);
        if (_isRepeatEnabled) {
          unawaited(_replayCurrentSong());
        } else {
          unawaited(_playNextSong(autoPlay: true));
        }
      }
    });
  }

  Future<void> _replayCurrentSong() async {
    _currentPos = Duration.zero;
    _lastSeenStreamPos = Duration.zero;
    _linuxStartOffset = Duration.zero;
    setState(() {
      _progress = 0.0;
      _isPlaying = true;
      _isLoadingAudio = false;
    });
    if (Platform.isLinux) {
      final path = _lastLinuxFilePath;
      if (path != null && File(path).existsSync()) {
        await _playLinuxFile(path, startAt: Duration.zero);
      } else {
        await _loadSong(_currentSong, autoPlay: true);
      }
      return;
    }
    try {
      await _player.seek(Duration.zero);
      await _player.play();
    } catch (_) {}
  }

  Future<void> _loadSong(SongItem song, {required bool autoPlay}) async {
    final token = ++_loadToken;
    final messenger = ScaffoldMessenger.of(context);

    _currentPos = Duration.zero;
    _lastSeenStreamPos = Duration.zero;
    _linuxStartOffset = Duration.zero;

    setState(() {
      _isLoadingAudio = true;
      _progress = 0.0;
      _totalDuration = song.duration > Duration.zero
          ? song.duration
          : const Duration(minutes: 3);
      _isPlaying = false;
    });

    try {
      if (Platform.isLinux) {
        await _stopLinuxAudio(manual: true);
      } else {
        try {
          await _player.stop();
        } catch (_) {}
      }
      if (token != _loadToken || !mounted) return;

      final filePath = await _ytDlpService.downloadAudioToTemp(
        title: song.title,
        artist: song.artist,
      );

      if (token != _loadToken || !mounted) return;

      if (filePath != null && filePath.isNotEmpty) {
        if (Platform.isLinux) {
          _lastLinuxFilePath = filePath;
          if (autoPlay) {
            await _playLinuxFile(filePath, startAt: Duration.zero);
          } else if (mounted && token == _loadToken) {
            setState(() => _isLoadingAudio = false);
          }
          return;
        }

        try {
          await _player.setLoopMode(
            _isRepeatEnabled ? LoopMode.one : LoopMode.off,
          );
          final dur = await _player
              .setFilePath(filePath)
              .timeout(const Duration(seconds: 15));
          if (token != _loadToken || !mounted) return;
          if (dur != null && dur > Duration.zero) {
            setState(() => _totalDuration = dur);
          }
          if (autoPlay) {
            setState(() {
              _isPlaying = true;
              _isLoadingAudio = false;
            });
            await _player.play();
          } else if (mounted && token == _loadToken) {
            setState(() => _isLoadingAudio = false);
          }
        } catch (e) {
          debugPrint('[Korko] Error en just_audio: $e');
          if (mounted && token == _loadToken) {
            setState(() {
              _isPlaying = false;
              _isLoadingAudio = false;
            });
            messenger.showSnackBar(
              SnackBar(
                content: Text(
                  'Error al reproducir "${song.title}" en el dispositivo.',
                ),
                duration: const Duration(seconds: 3),
              ),
            );
          }
        }
        return;
      }

      if (mounted && token == _loadToken) {
        setState(() {
          _isPlaying = false;
          _isLoadingAudio = false;
        });
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'No se pudo obtener el audio de "${song.title}".',
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      debugPrint('[Korko] Error reproduciendo "${song.title}": $e');
      if (mounted && token == _loadToken) {
        setState(() {
          _isPlaying = false;
          _isLoadingAudio = false;
        });
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Fallo al cargar "${song.title}". Revisa la conexión o reintenta.',
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted && token == _loadToken) {
        setState(() => _isLoadingAudio = false);
      }
    }
  }

  Future<void> _togglePlay() async {
    if (Platform.isLinux) {
      if (_isPlaying || _linuxAudioProc != null) {
        _linuxStartOffset = _currentPos;
        await _stopLinuxAudio(manual: true);
        if (mounted) setState(() => _isPlaying = false);
        return;
      }
      if (_isLoadingAudio) return;
      final path = _lastLinuxFilePath;
      if (path != null && File(path).existsSync()) {
        await _playLinuxFile(path, startAt: _linuxStartOffset);
      } else {
        await _loadSong(_currentSong, autoPlay: true);
      }
      return;
    }

    if (_isPlaying || _player.playing) {
      setState(() => _isPlaying = false);
      try {
        await _player.pause();
      } catch (_) {}
      return;
    }

    if (_player.audioSource == null ||
        _player.processingState == ProcessingState.idle) {
      if (!_isLoadingAudio) {
        await _loadSong(_currentSong, autoPlay: true);
      }
    } else {
      setState(() {
        _isPlaying = true;
        _isLoadingAudio = false;
      });
      try {
        await _player.play();
      } catch (_) {}
    }
  }

  Future<void> _selectSong(
    SongItem song, {
    List<SongItem>? contextQueue,
    bool openPlayer = true,
  }) async {
    if (_currentPos > Duration.zero || _progress > 0.0) {
      _recordCurrentListeningProgress();
    }

    ++_loadToken;
    if (Platform.isLinux) {
      await _stopLinuxAudio(manual: true);
    } else {
      try {
        await _player.stop();
      } catch (_) {}
    }

    final rawQueue = (contextQueue != null && contextQueue.isNotEmpty)
        ? List<SongItem>.from(contextQueue)
        : List<SongItem>.from(_queue);
    final baseQueue = _applyTasteAlgorithm(rawQueue);

    var idx = baseQueue.indexWhere((s) => s.id == song.id);
    if (idx == -1) {
      idx = baseQueue.indexWhere(
        (s) =>
            s.title.toLowerCase() == song.title.toLowerCase() &&
            s.artist.toLowerCase() == song.artist.toLowerCase(),
      );
    }
    if (idx == -1) {
      baseQueue.insert(0, song);
      idx = 0;
    }

    setState(() {
      _queue = baseQueue;
      _songIndex = idx;
      _overrideSong = baseQueue[idx];
      _progress = 0.0;
      _totalDuration = song.duration > Duration.zero
          ? song.duration
          : const Duration(minutes: 3);
      _isPlaying = false;
      _showProfile = false;
      if (openPlayer) _showFullPlayer = true;
    });

    await _persistCurrentSongState(baseQueue[idx], idx);
    await _loadSong(baseQueue[idx], autoPlay: true);

    unawaited(_appendArtistRadioIfNeeded(song.artist));
  }

  Future<void> _appendArtistRadioIfNeeded(String artistName) async {
    if (_isExpandingArtistQueue || artistName.trim().isEmpty) return;
    _isExpandingArtistQueue = true;
    try {
      final sameArtistCount = _queue
          .where((s) => s.artist.toLowerCase() == artistName.toLowerCase())
          .length;
      if (sameArtistCount >= 8) return;

      final fetched = await _catalogService.searchByArtist(
        artistName,
        limit: 40,
      );
      if (!mounted || fetched.isEmpty) return;

      final existingKeys = _queue
          .map((s) => '${s.title.toLowerCase()}|${s.artist.toLowerCase()}')
          .toSet();

      final additions = <SongItem>[];
      for (final track in fetched) {
        final key =
            '${track.title.toLowerCase()}|${track.artist.toLowerCase()}';
        if (existingKeys.add(key)) {
          additions.add(track);
        }
      }

      if (additions.isNotEmpty && mounted) {
        setState(() {
          _queue = _applyTasteAlgorithm([..._queue, ...additions]);
        });
      }
    } catch (_) {
    } finally {
      _isExpandingArtistQueue = false;
    }
  }

  Future<void> _playNextSong({bool autoPlay = true}) async {
    if (_queue.isEmpty) return;
    _recordCurrentListeningProgress();

    if (_isShuffleEnabled && _queue.length > 1) {
      var randomIdx = _random.nextInt(_queue.length);
      if (randomIdx == _songIndex) {
        randomIdx = (randomIdx + 1) % _queue.length;
      }
      final randomSong = _queue[randomIdx];
      setState(() {
        _songIndex = randomIdx;
        _overrideSong = randomSong;
      });
      await _persistCurrentSongState(randomSong, randomIdx);
      await _loadSong(randomSong, autoPlay: autoPlay);
      return;
    }

    final currentArtist = _currentSong.artist.toLowerCase();
    var nextIdx = (_songIndex + 1) % _queue.length;

    if (_songIndex + 1 >= _queue.length) {
      await _appendArtistRadioIfNeeded(_currentSong.artist);
      if (_songIndex + 1 < _queue.length) {
        nextIdx = _songIndex + 1;
      }
    }

    final sameArtistCandidates = <int>[];
    for (var i = 0; i < _queue.length; i++) {
      if (i != _songIndex && _queue[i].artist.toLowerCase() == currentArtist) {
        sameArtistCandidates.add(i);
      }
    }

    if (_songIndex + 1 >= _queue.length && sameArtistCandidates.isNotEmpty) {
      final afterCurrent =
          sameArtistCandidates.where((i) => i > _songIndex).toList();
      nextIdx = afterCurrent.isNotEmpty
          ? afterCurrent.first
          : sameArtistCandidates[_random.nextInt(sameArtistCandidates.length)];
    }

    final nextSong = _queue[nextIdx];
    setState(() {
      _songIndex = nextIdx;
      _overrideSong = nextSong;
    });
    await _persistCurrentSongState(nextSong, nextIdx);
    await _loadSong(nextSong, autoPlay: autoPlay);
  }

  Future<void> _playPreviousSong() async {
    if (_queue.isEmpty) return;
    if (_currentPos.inSeconds > 3) {
      await _seekTo(0.0);
      return;
    }
    _recordCurrentListeningProgress();
    final prevIdx = (_songIndex - 1 + _queue.length) % _queue.length;
    final prevSong = _queue[prevIdx];
    setState(() {
      _songIndex = prevIdx;
      _overrideSong = prevSong;
    });
    await _persistCurrentSongState(prevSong, prevIdx);
    await _loadSong(prevSong, autoPlay: true);
  }

  Future<void> _seekTo(double value) async {
    final clamped = value.clamp(0.0, 1.0);
    final durFromPlayer = Platform.isLinux ? null : _player.duration;
    final effectiveDuration =
        (durFromPlayer != null && durFromPlayer > Duration.zero)
            ? durFromPlayer
            : (_totalDuration > Duration.zero
                ? _totalDuration
                : const Duration(minutes: 3));
    final targetMs = (effectiveDuration.inMilliseconds * clamped).round();
    final targetPos = Duration(milliseconds: targetMs);

    _currentPos = targetPos;
    _lastSeenStreamPos = targetPos;
    _linuxStartOffset = targetPos;
    _applyClockUpdate(targetPos);

    if (Platform.isLinux) {
      final path = _lastLinuxFilePath;
      if (path != null && File(path).existsSync()) {
        await _playLinuxFile(path, startAt: targetPos);
      }
      return;
    }

    try {
      if (_player.audioSource != null) {
        await _player.seek(targetPos);
      }
    } catch (_) {}
  }

  Widget _buildProfileChip(Color glowColor, String displayUserName) {
    final avatarPath = widget.profile.avatarPath.trim();
    final hasAvatarFile = avatarPath.isNotEmpty && File(avatarPath).existsSync();
    final initial = displayUserName.trim().isNotEmpty
        ? displayUserName.trim().substring(0, 1).toUpperCase()
        : 'K';

    return GestureDetector(
      onTap: () => setState(() => _showProfile = true),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 150),
        padding: const EdgeInsets.only(left: 4, right: 10, top: 4, bottom: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF14141E).withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: glowColor.withValues(alpha: 0.45),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: glowColor.withValues(alpha: 0.25),
              ),
              child: ClipOval(
                child: hasAvatarFile
                    ? Image.file(
                        File(avatarPath),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Center(
                          child: Text(
                            initial,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      )
                    : Center(
                        child: Text(
                          initial,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                displayUserName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _recordCurrentListeningProgress();
    _clockTimer?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _playerStateSub?.cancel();
    unawaited(_stopLinuxAudio(manual: true));
    _player.dispose();
    unawaited(_ytDlpService.cleanupTempFiles());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safeNavIndex = _navIndex.clamp(0, 3);
    final activeSong = _currentSong;
    final glowColor = activeSong.accentGlow;
    final displayUserName = widget.userName.trim().isNotEmpty
        ? widget.userName.trim()
        : widget.profile.displayName;

    final tabs = <Widget>[
      HomeScreen(
        key: const ValueKey('tab_home'),
        songs: _catalogSongs,
        currentSong: activeSong,
        isPlaying: _isPlaying,
        enableGlass: widget.enableGlass,
        userName: displayUserName,
        onSelectSong: (song) => _selectSong(
          song,
          contextQueue: _catalogSongs,
          openPlayer: true,
        ),
        onSelectQueueSong: (song, list) => _selectSong(
          song,
          contextQueue: list,
          openPlayer: true,
        ),
        onOpenSearchWithQuery: (q) => setState(() {
          _searchSeedQuery = q;
          _showFullPlayer = false;
          _showProfile = false;
          _navIndex = 3;
        }),
        onOpenSearch: () => setState(() {
          _showFullPlayer = false;
          _showProfile = false;
          _navIndex = 3;
        }),
      ),
      ExploreScreen(
        key: const ValueKey('tab_explore'),
        songs: _catalogSongs,
        enableGlass: widget.enableGlass,
        onSelectMoodQuery: (q) => setState(() {
          _searchSeedQuery = q;
          _showFullPlayer = false;
          _showProfile = false;
          _navIndex = 3;
        }),
        onSelectSong: (song) => _selectSong(
          song,
          contextQueue: _catalogSongs,
          openPlayer: true,
        ),
      ),
      LibraryScreen(
        key: const ValueKey('tab_library'),
        songs: _catalogSongs,
        favoriteSongs: _buildFavoriteSongs(),
        currentSong: activeSong,
        isPlaying: _isPlaying,
        enableGlass: widget.enableGlass,
        isSongLiked: _isSongLiked,
        onToggleLike: _toggleLike,
        onSelectSong: (song) => _selectSong(
          song,
          contextQueue: _catalogSongs,
          openPlayer: true,
        ),
        onSelectQueueSong: (song, list) => _selectSong(
          song,
          contextQueue: list,
          openPlayer: true,
        ),
      ),
      SearchScreen(
        key: const ValueKey('tab_search'),
        songs: _catalogSongs,
        currentSong: activeSong,
        isPlaying: _isPlaying,
        enableGlass: widget.enableGlass,
        initialQuery: _searchSeedQuery,
        onSelectSong: (song) => _selectSong(song, openPlayer: true),
        onSelectSongFromQueue: (song, list) => _selectSong(
          song,
          contextQueue: list,
          openPlayer: true,
        ),
      ),
    ];

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.0, -0.55),
                  radius: 1.25,
                  colors: [
                    glowColor.withValues(alpha: 0.24),
                    glowColor.withValues(alpha: 0.07),
                    const Color(0xFF0A0A10),
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 650),
                curve: Curves.easeOutCubic,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.12),
                      const Color(0xFF0A0A10).withValues(alpha: 0.78),
                      const Color(0xFF09090E),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: child,
              ),
              child: tabs[safeNavIndex],
            ),
          ),
          if (!_showFullPlayer && !_showProfile && safeNavIndex != 0)
            SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.only(top: 10, right: 16),
                  child: _buildProfileChip(glowColor, displayUserName),
                ),
              ),
            ),
          if (!_showFullPlayer && !_showProfile)
            Positioned(
              left: 0,
              right: 0,
              bottom: 62,
              child: MiniPlayerBar(
                song: activeSong,
                isPlaying: _isPlaying,
                enableGlass: widget.enableGlass,
                progress: _progress,
                onPlayPause: _togglePlay,
                onNext: () => _playNextSong(autoPlay: true),
                onOpenPlayer: () => setState(() => _showFullPlayer = true),
              ),
            ),
          if (_showProfile && !_showFullPlayer)
            Positioned.fill(
              child: Container(
                color: const Color(0xFF09090F).withValues(alpha: 0.98),
                child: ProfileScreen(
                  profile: widget.profile,
                  localFavoritesCount: _favoriteKeys.length,
                  accentColor: glowColor,
                  enableGlass: widget.enableGlass,
                  onToggleGlass: widget.onToggleGlass,
                  onSaveProfile: (updated) {
                    unawaited(_applyUpdatedProfile(updated));
                  },
                  onClose: () => setState(() => _showProfile = false),
                ),
              ),
            ),
          AnimatedSlide(
            offset: _showFullPlayer ? Offset.zero : const Offset(0, 1),
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            child: IgnorePointer(
              ignoring: !_showFullPlayer,
              child: AnimatedOpacity(
                opacity: _showFullPlayer ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 220),
                child: GestureDetector(
                  onVerticalDragEnd: (details) {
                    if ((details.primaryVelocity ?? 0) > 220) {
                      setState(() => _showFullPlayer = false);
                    }
                  },
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Container(color: const Color(0xFF08080D)),
                      ),
                      Positioned.fill(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 600),
                          curve: Curves.easeOutCubic,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                glowColor.withValues(alpha: 0.32),
                                const Color(0xFF0C0C12).withValues(alpha: 0.94),
                                const Color(0xFF07070B),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Column(
                        children: [
                          SafeArea(
                            bottom: false,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                              child: Column(
                                children: [
                                  Container(
                                    width: 38,
                                    height: 4,
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.25),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => setState(
                                          () => _showFullPlayer = false,
                                        ),
                                        icon: const Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          color: Colors.white70,
                                          size: 26,
                                        ),
                                      ),
                                      Text(
                                        _isLoadingAudio
                                            ? 'Preparando audio...'
                                            : 'Reproduciendo ahora',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white60,
                                        ),
                                      ),
                                      const SizedBox(width: 40),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Expanded(
                            child: PlayerScreen(
                              song: activeSong,
                              isPlaying: _isPlaying,
                              isRepeatEnabled: _isRepeatEnabled,
                              isShuffleEnabled: _isShuffleEnabled,
                              isLiked: _isSongLiked(activeSong),
                              progress: _progress,
                              enableGlass: widget.enableGlass,
                              onToggleGlass: widget.onToggleGlass,
                              onTogglePlay: _togglePlay,
                              onToggleRepeat: _toggleRepeat,
                              onToggleShuffle: _toggleShuffle,
                              onToggleLike: () => _toggleLike(activeSong),
                              onNext: () => _playNextSong(autoPlay: true),
                              onPrevious: _playPreviousSong,
                              onSeek: _seekTo,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: (_showFullPlayer || _showProfile)
          ? null
          : CustomGlassNavBar(
              currentIndex: safeNavIndex,
              enableGlass: widget.enableGlass,
              onTap: (index) => setState(() {
                _showFullPlayer = false;
                _showProfile = false;
                _navIndex = index.clamp(0, 3);
              }),
            ),
    );
  }
}