import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../library/song.dart';
import '../playlists/playlist.dart';
import '../playlists/playlists.dart';
import '../providers.dart';
import 'add_to_playlist.dart';
import 'delete_song.dart';
import 'rename_song.dart';

enum _Action { playNext, favorite, addToPlaylist, rename, remove, delete }

/// Izbornik uz pjesmu, isti u svim popisima.
class SongMenu extends ConsumerWidget {
  const SongMenu(
    this.song, {
    super.key,
    this.onRemove,
    this.inFavorites = false,
  });

  final Song song;

  /// Miče pjesmu s otvorene playliste; `null` izvan playliste.
  final VoidCallback? onRemove;

  /// Otvorena playlista su omiljene, pa je micanje s nje isto što i iz njih.
  final bool inFavorites;

  void _playNext(BuildContext context, WidgetRef ref) {
    unawaited(ref.read(playbackProvider).playNext(song));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).playsNext(song.title)),
        ),
      );
  }

  void _toggleFavorite(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final playlists = ref.read(playlistsProvider.notifier);
    final finder = SongFinder([song]);
    final index = withFavorites(ref.read(playlistsProvider)).first.songs
        .indexWhere((saved) => finder.findOnDevice(saved) != null);
    playlists.toggleFavorite(song);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            index == -1 ? l10n.favoriteAdded : l10n.favoriteRemoved,
          ),
          persist: false,
          action: SnackBarAction(
            label: l10n.undo,
            // Maknuta pjesma vraća se na svoje mjesto.
            onPressed: () => index == -1
                ? playlists.toggleFavorite(song)
                : playlists.insertSong(favoritesId, index, song),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final danger = Theme.of(context).colorScheme.error;
    return PopupMenuButton<_Action>(
      tooltip: l10n.more,
      onSelected: (action) => switch (action) {
        _Action.playNext => _playNext(context, ref),
        _Action.favorite => _toggleFavorite(context, ref),
        _Action.addToPlaylist => showAddToPlaylist(context, song),
        _Action.rename => renameSong(context, ref, song),
        _Action.remove => onRemove!(),
        _Action.delete => deleteSong(context, ref, song),
      },
      itemBuilder: (_) => [
        for (final (action, icon, label) in [
          (_Action.playNext, Icons.queue_play_next, l10n.playNext),
          if (!inFavorites)
            if (ref.read(playlistsProvider.notifier).isFavorite(song))
              (_Action.favorite, Icons.favorite, l10n.removeFavorite)
            else
              (_Action.favorite, Icons.favorite_border, l10n.addFavorite),
          (_Action.addToPlaylist, Icons.playlist_add, l10n.addToPlaylist),
          (_Action.rename, Icons.edit_outlined, l10n.renameSong),
          if (onRemove != null)
            if (inFavorites)
              (_Action.remove, Icons.favorite, l10n.removeFavorite)
            else
              (_Action.remove, Icons.playlist_remove, l10n.removeFromPlaylist),
          (_Action.delete, Icons.delete_outline, l10n.deleteSong),
        ])
          PopupMenuItem(
            value: action,
            child: Row(
              spacing: 12,
              children: [
                Icon(icon, color: action == _Action.delete ? danger : null),
                Flexible(
                  child: Text(
                    label,
                    style: action == _Action.delete
                        ? TextStyle(color: danger)
                        : null,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
