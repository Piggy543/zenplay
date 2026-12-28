import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../library/song.dart';
import '../library/song_order.dart';
import '../library/song_search.dart';
import '../playlists/playlist.dart';
import '../playlists/playlists.dart';
import '../providers.dart';
import 'all_songs_view.dart';
import 'format.dart';
import 'drag_handle.dart';
import 'illustrations.dart';
import 'message_view.dart';
import 'mini_player.dart';
import 'name_dialog.dart';
import 'player_screen.dart';
import 'searchable_list.dart';
import 'song_menu.dart';
import 'song_order_menu.dart';
import 'song_picker_screen.dart';
import 'song_tile.dart';

enum _Action { rename, delete }

class PlaylistScreen extends ConsumerWidget {
  const PlaylistScreen({super.key, required this.playlistId});

  final int playlistId;

  Future<void> _rename(
    BuildContext context,
    WidgetRef ref,
    Playlist playlist,
  ) async {
    final name = await showNameDialog(
      context,
      title: AppLocalizations.of(context).renamePlaylist,
      initial: playlist.name,
    );
    if (name != null) {
      ref.read(playlistsProvider.notifier).rename(playlistId, name);
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Playlist playlist,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        return AlertDialog(
          title: Text(l10n.deletePlaylistQuestion(playlist.name)),
          content: Text(l10n.deletePlaylistBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.delete),
            ),
          ],
        );
      },
    );
    if (!(confirmed ?? false) || !context.mounted) return;
    Navigator.pop(context);
    ref.read(playlistsProvider.notifier).delete(playlistId);
  }

  Future<void> _chooseSongs(BuildContext context, WidgetRef ref) async {
    final songs = await Navigator.of(context).push<List<Song>>(
      MaterialPageRoute(
        builder: (_) => SongPickerScreen(
          selected: withFavorites(ref.read(playlistsProvider))
              .firstWhere((list) => list.id == playlistId)
              .songs,
        ),
      ),
    );
    if (songs != null) {
      ref.read(playlistsProvider.notifier).setSongs(playlistId, songs);
    }
  }

  /// Trajno reda pjesme. Nakon toga se i dalje mogu povlačiti.
  void _arrange(
    BuildContext context,
    WidgetRef ref,
    Playlist playlist,
    SongOrder order,
  ) {
    final l10n = AppLocalizations.of(context);
    final playlists = ref.read(playlistsProvider.notifier);
    // Datum dodavanja i trenutni naziv zna samo popis s mobitela.
    final finder = SongFinder(ref.read(songsProvider).value ?? const []);
    final saved = <Song, List<Song>>{};
    for (final song in playlist.songs) {
      saved.putIfAbsent(finder.findOnDevice(song) ?? song, () => []).add(song);
    }
    playlists.setSongs(playlist.id, [
      for (final song in arrangeSongs(saved.keys.toList(), order))
        ...saved[song]!,
    ]);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.playlistArranged),
          persist: false,
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () => playlists.setSongs(playlist.id, playlist.songs),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final playlist = withFavorites(ref.watch(playlistsProvider))
        .where((list) => list.id == playlistId)
        .firstOrNull;
    // Playlista je upravo obrisana, a ekran se još zatvara.
    if (playlist == null) return const Scaffold();

    return Scaffold(
      appBar: AppBar(
        title: Text(playlistName(l10n, playlist)),
        actions: [
          if (playlist.songs.length > 1)
            SongOrderMenu(
              tooltip: l10n.arrangePlaylist,
              onSelected: (order) => _arrange(context, ref, playlist, order),
            ),
          IconButton(
            tooltip: l10n.chooseSongs,
            onPressed: () => _chooseSongs(context, ref),
            icon: const Icon(Icons.playlist_add),
          ),
          if (!playlist.isFavorites)
            PopupMenuButton<_Action>(
              tooltip: l10n.more,
              onSelected: (action) => switch (action) {
                _Action.rename => _rename(context, ref, playlist),
                _Action.delete => _delete(context, ref, playlist),
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: _Action.rename,
                  child: Text(l10n.renamePlaylist),
                ),
                PopupMenuItem(
                  value: _Action.delete,
                  child: Text(l10n.deletePlaylist),
                ),
              ],
            ),
        ],
      ),
      body: playlist.songs.isEmpty
          ? MessageView(
              picture: IllustrationView(
                playlist.isFavorites
                    ? Illustration.favorites
                    : Illustration.playlists,
              ),
              title: playlist.isFavorites
                  ? l10n.noFavoritesTitle
                  : l10n.emptyPlaylistTitle,
              body: playlist.isFavorites ? l10n.noFavoritesBody : null,
              action: l10n.chooseSongs,
              onAction: () => _chooseSongs(context, ref),
            )
          : SongsGate(
              builder: (context, onDevice) => _Songs(playlist, onDevice),
            ),
      bottomNavigationBar: const SafeArea(child: MiniPlayer()),
    );
  }
}

class _Songs extends ConsumerWidget {
  const _Songs(this.playlist, this.onDevice);

  final Playlist playlist;
  final List<Song> onDevice;

  void _remove(BuildContext context, Playlists playlists, int index) {
    final l10n = AppLocalizations.of(context);
    final song = playlist.songs[index];
    playlists.removeSong(playlist.id, index);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.removedFromPlaylist(song.title)),
          persist: false,
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () => playlists.insertSong(playlist.id, index, song),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final playback = ref.watch(playbackProvider);
    final playlists = ref.read(playlistsProvider.notifier);
    final finder = SongFinder(onDevice);
    final found = [
      for (final saved in playlist.songs) finder.findOnDevice(saved),
    ];
    final playable = found.nonNulls.toList();

    void play([Song? song]) => playback.playSongs(
      playable,
      index: song == null ? null : playable.indexOf(song),
      title: playlistName(l10n, playlist),
      stopAfterEach: playlist.stopAfterEach,
    );

    void setStopAfterEach(bool value) {
      playlists.setStopAfterEach(playlist.id, value);
      // Vrijedi odmah, i za pjesmu koja upravo svira.
      if (playback.playingFrom.value == playlistName(l10n, playlist)) {
        playback.setStopAfterEach(value);
      }
    }

    SongTile tile(int index, Song? current, {Widget? handle}) {
      final song = found[index];
      return SongTile(
        key: ValueKey(playlist.songs[index].id),
        song: song ?? playlist.songs[index],
        missing: song == null,
        playing: song != null && song.id == current?.id,
        onTap: song == null
            ? null
            : () =>
                  song.id == current?.id &&
                      playback.playingFrom.value == playlistName(l10n, playlist)
                  ? openPlayer(context)
                  : play(song),
        leading: handle,
        trailing: song == null
            ? IconButton(
                tooltip: l10n.removeFromPlaylist,
                onPressed: () => _remove(context, playlists, index),
                icon: const Icon(Icons.close),
              )
            : SongMenu(
                song,
                onRemove: () => _remove(context, playlists, index),
                inFavorites: playlist.isFavorites,
              ),
      );
    }

    return ValueListenableBuilder(
      valueListenable: playback.currentSong,
      builder: (context, current, _) => SearchableList(
        // Mjesta na playlisti, da se zna koju pjesmu maknuti.
        items: [for (var index = 0; index < found.length; index++) index],
        textOf: (index) => songText(found[index] ?? playlist.songs[index]),
        // Dok se traži, povlačenje nema smisla jer se ne vidi cijeli popis.
        builder: (context, shown, searching) => searching
            ? ListView.builder(
                itemCount: shown.length,
                itemBuilder: (_, row) => tile(shown[row], current),
              )
            : ReorderableListView.builder(
                buildDefaultDragHandles: false,
                header: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(l10n.songCount(playlist.songs.length)),
                          ),
                          FilledButton.icon(
                            onPressed: playable.isEmpty ? null : play,
                            icon: const Icon(Icons.play_arrow),
                            label: Text(l10n.playPlaylist),
                          ),
                        ],
                      ),
                    ),
                    SwitchListTile(
                      secondary: Icon(
                        Icons.stop_circle_outlined,
                        color: playlist.stopAfterEach
                            ? Theme.of(context).colorScheme.tertiary
                            : null,
                      ),
                      title: Text(l10n.stopAfterEach),
                      value: playlist.stopAfterEach,
                      onChanged: setStopAfterEach,
                    ),
                  ],
                ),
                itemCount: found.length,
                onReorderItem: (from, to) =>
                    playlists.moveSong(playlist.id, from, to),
                itemBuilder: (_, index) =>
                    tile(index, current, handle: DragHandle(index)),
              ),
      ),
    );
  }
}
