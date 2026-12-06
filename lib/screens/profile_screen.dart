import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../models/user_profile.dart';

class ProfileScreen extends StatefulWidget {
  final UserProfile profile;
  final int localFavoritesCount;
  final Color accentColor;
  final bool enableGlass;
  final ValueChanged<bool> onToggleGlass;
  final ValueChanged<UserProfile> onSaveProfile;
  final VoidCallback? onClose;

  const ProfileScreen({
    super.key,
    required this.profile,
    required this.localFavoritesCount,
    required this.accentColor,
    required this.enableGlass,
    required this.onToggleGlass,
    required this.onSaveProfile,
    this.onClose,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late UserProfile _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.profile;
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile != widget.profile) {
      _draft = widget.profile;
    }
  }

  void _commit(UserProfile updated) {
    if (!mounted) return;
    setState(() => _draft = updated);
    widget.onSaveProfile(updated);
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _editIdentityDialog() async {
    if (!mounted) return;

    final nameCtrl = TextEditingController(text: _draft.displayName);
    final bioCtrl = TextEditingController(text: _draft.bio);
    final avatarCtrl = TextEditingController(text: _draft.avatarPath);
    final genresCtrl = TextEditingController(
      text: _draft.favoriteGenres.join(', '),
    );

    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF14141C),
        title: const Text(
          'Editar perfil',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Nombre visible',
                  labelStyle: TextStyle(color: Colors.white60),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: bioCtrl,
                maxLines: 2,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Descripción / mood',
                  labelStyle: TextStyle(color: Colors.white60),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: genresCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Géneros favoritos (separados por coma)',
                  hintText: 'Reggaeton, Trap, Urban, Dancehall',
                  hintStyle: TextStyle(color: Colors.white30),
                  labelStyle: TextStyle(color: Colors.white60),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: avatarCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Ruta local de foto de perfil (.jpg / .png)',
                  hintText: '/home/usuario/Imágenes/perfil.png',
                  hintStyle: TextStyle(color: Colors.white30),
                  labelStyle: TextStyle(color: Colors.white60),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar', style: TextStyle(color: Colors.white60)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: widget.accentColor),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    if (saved == true && mounted) {
      final newName = nameCtrl.text.trim().isEmpty
          ? 'Oyente Korko'
          : nameCtrl.text.trim();
      final parsedGenres = genresCtrl.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      _commit(
        _draft.copyWith(
          displayName: newName,
          bio: bioCtrl.text.trim(),
          avatarPath: avatarCtrl.text.trim(),
          favoriteGenres: parsedGenres.isNotEmpty
              ? parsedGenres
              : _draft.favoriteGenres,
        ),
      );
    }

    Future<void>.delayed(const Duration(milliseconds: 250), () {
      nameCtrl.dispose();
      bioCtrl.dispose();
      avatarCtrl.dispose();
      genresCtrl.dispose();
    });
  }

  Future<void> _configureServiceDialog({
    required bool isSpotify,
  }) async {
    if (!mounted) return;

    final current = isSpotify ? _draft.spotify : _draft.youtubeMusic;
    final label = isSpotify ? 'Spotify' : 'YouTube Music';

    final accountCtrl = TextEditingController(
      text: current.accountLabel.isNotEmpty
          ? current.accountLabel
          : (isSpotify ? '@mi_spotify' : '@mi_ytmusic'),
    );
    final artistsCtrl = TextEditingController(
      text: current.topArtists.join(', '),
    );

    final action = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF14141C),
        title: Text(
          'Vincular $label',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Define los artistas que quieres impulsar en $label para reordenar el catálogo y las colas.',
                style: const TextStyle(color: Colors.white60, fontSize: 12.5),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: accountCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Cuenta / usuario de $label',
                  labelStyle: const TextStyle(color: Colors.white60),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: artistsCtrl,
                maxLines: 2,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Artistas que quieres impulsar (separados por coma)',
                  hintText: 'Feid, Blessd, Bad Bunny, Mora',
                  hintStyle: const TextStyle(color: Colors.white30),
                  labelStyle: const TextStyle(color: Colors.white60),
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (current.connected)
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('disconnect'),
              child: const Text(
                'Desvincular',
                style: TextStyle(color: Colors.redAccent),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('cancel'),
            child: const Text('Cancelar', style: TextStyle(color: Colors.white60)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: widget.accentColor),
            onPressed: () => Navigator.of(ctx).pop('connect'),
            child: const Text('Guardar y aplicar'),
          ),
        ],
      ),
    );

    if (!mounted) return;

    if (action == 'disconnect') {
      const disconnected = ConnectedServiceStatus(connected: false);
      _commit(
        isSpotify
            ? _draft.copyWith(spotify: disconnected)
            : _draft.copyWith(youtubeMusic: disconnected),
      );
      _showSnack('$label desvinculada.');
    } else if (action == 'connect') {
      final artists = artistsCtrl.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      final updatedService = ConnectedServiceStatus(
        connected: true,
        accountLabel: accountCtrl.text.trim().isEmpty
            ? label
            : accountCtrl.text.trim(),
        importedLikesCount: artists.length * 15,
        importedSubscriptionsCount: artists.length,
        topArtists: artists,
        lastSyncedAt: DateTime.now(),
      );

      _commit(
        isSpotify
            ? _draft.copyWith(
                spotify: updatedService,
                useSpotifyLikesForAlgorithm: true,
                prioritizeFollowedArtists: true,
              )
            : _draft.copyWith(
                youtubeMusic: updatedService,
                useYtMusicSubsForAlgorithm: true,
                prioritizeFollowedArtists: true,
              ),
      );
      _showSnack(
        artists.isEmpty
            ? '$label vinculada.'
            : '$label aplicada: ${artists.join(', ')}.',
      );
    }

    Future<void>.delayed(const Duration(milliseconds: 250), () {
      accountCtrl.dispose();
      artistsCtrl.dispose();
    });
  }

  Widget _buildAvatar() {
    final path = _draft.avatarPath.trim();
    final hasFile = path.isNotEmpty && File(path).existsSync();
    final trimmedName = _draft.displayName.trim();
    final initial = trimmedName.isNotEmpty
        ? trimmedName.substring(0, 1).toUpperCase()
        : 'K';

    return GestureDetector(
      onTap: _editIdentityDialog,
      child: Stack(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: widget.accentColor.withValues(alpha: 0.75),
                width: 2,
              ),
            ),
            child: ClipOval(
              child: hasFile
                  ? Image.file(
                      File(path),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _initialCircle(initial),
                    )
                  : _initialCircle(initial),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF1A1A24),
                border: Border.all(color: Colors.white24),
              ),
              child: const Icon(
                Icons.camera_alt_rounded,
                size: 13,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _initialCircle(String initial) {
    return Container(
      color: const Color(0xFF1A1A24),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: const TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildServiceCard({
    required String title,
    required IconData icon,
    required Color brandColor,
    required ConnectedServiceStatus status,
    required VoidCallback onTap,
  }) {
    final subtitle = status.connected
        ? '${status.topArtists.length} artistas activos'
        : 'Sin vincular · Toca para configurar';

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: const Color(0xFF14141C),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: status.connected
              ? brandColor.withValues(alpha: 0.42)
              : Colors.white10,
          width: 0.8,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: brandColor.withValues(alpha: 0.16),
                  ),
                  child: Icon(icon, color: brandColor, size: 20),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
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
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    color: status.connected
                        ? brandColor.withValues(alpha: 0.2)
                        : const Color(0xFF1E1E28),
                  ),
                  child: Text(
                    status.connected ? 'Vinculada' : 'Conectar',
                    style: TextStyle(
                      color: status.connected ? Colors.white : Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSwitchCard({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool>? onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF14141C),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.white10, width: 0.8),
      ),
      child: SwitchListTile(
        value: value,
        onChanged: onChanged,
        activeThumbColor: Colors.white,
        activeTrackColor: widget.accentColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: Colors.white54, fontSize: 11.5),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final boostArtists = _draft.algorithmBoostArtists;

    return SafeArea(
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 120),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Perfil',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: -0.6,
                ),
              ),
              Row(
                children: [
                  IconButton(
                    onPressed: _editIdentityDialog,
                    icon: const Icon(Icons.edit_rounded, color: Colors.white70),
                    tooltip: 'Editar perfil',
                  ),
                  if (widget.onClose != null)
                    IconButton(
                      onPressed: widget.onClose,
                      icon: const Icon(Icons.close_rounded, color: Colors.white70),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF15151D),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.white10, width: 0.8),
            ),
            child: Row(
              children: [
                _buildAvatar(),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _draft.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _draft.bio.isEmpty
                            ? 'Toca para editar tu perfil'
                            : _draft.bio,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white54,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _pill('${widget.localFavoritesCount} favoritos'),
                          _pill('${_draft.totalExternalSignals} señales'),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Cuentas vinculadas',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 10),
          _buildServiceCard(
            title: 'Spotify',
            icon: Icons.graphic_eq_rounded,
            brandColor: const Color(0xFF1DB954),
            status: _draft.spotify,
            onTap: () => _configureServiceDialog(isSpotify: true),
          ),
          _buildServiceCard(
            title: 'YouTube Music',
            icon: Icons.play_circle_fill_rounded,
            brandColor: const Color(0xFFFF3B30),
            status: _draft.youtubeMusic,
            onTap: () => _configureServiceDialog(isSpotify: false),
          ),
          const SizedBox(height: 16),
          const Text(
            'Algoritmo y preferencias',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 10),
          _buildSwitchCard(
            title: 'Usar artistas de Spotify',
            subtitle: 'Impulsa los artistas configurados en Spotify',
            value:
                _draft.useSpotifyLikesForAlgorithm && _draft.spotify.connected,
            onChanged: _draft.spotify.connected
                ? (v) => _commit(
                      _draft.copyWith(useSpotifyLikesForAlgorithm: v),
                    )
                : null,
          ),
          _buildSwitchCard(
            title: 'Usar artistas de YouTube Music',
            subtitle: 'Impulsa los artistas configurados en YouTube Music',
            value: _draft.useYtMusicSubsForAlgorithm &&
                _draft.youtubeMusic.connected,
            onChanged: _draft.youtubeMusic.connected
                ? (v) => _commit(
                      _draft.copyWith(useYtMusicSubsForAlgorithm: v),
                    )
                : null,
          ),
          _buildSwitchCard(
            title: 'Priorizar artistas afinados en la cola',
            subtitle: 'Reordena el catálogo y las colas según tus gustos',
            value: _draft.prioritizeFollowedArtists,
            onChanged: (v) => _commit(
              _draft.copyWith(prioritizeFollowedArtists: v),
            ),
          ),
          _buildSwitchCard(
            title: 'Efecto cristal (Liquid Glass)',
            subtitle: 'Activa o desactiva transparencias y desenfoque',
            value: widget.enableGlass,
            onChanged: widget.onToggleGlass,
          ),
          if (_draft.favoriteGenres.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              'Géneros prioritarios',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _draft.favoriteGenres
                  .map(
                    (g) => Chip(
                      backgroundColor: const Color(0xFF181822),
                      side: const BorderSide(color: Colors.white10),
                      label: Text(
                        g,
                        style: const TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (boostArtists.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              'Artistas activos en el algoritmo',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: boostArtists
                  .map(
                    (a) => Chip(
                      backgroundColor: const Color(0xFF181822),
                      side: const BorderSide(color: Colors.white10),
                      label: Text(
                        a,
                        style: const TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _pill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E28),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Colors.white10),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}