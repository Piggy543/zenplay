import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/playback.dart';
import '../l10n/app_localizations.dart';
import '../library/song.dart';
import '../library/song_library.dart';
import '../library/song_order.dart';
import '../playlists/playlists.dart';
import '../providers.dart';
import 'add_to_playlist.dart';
import 'illustrations.dart';
import 'message_view.dart';
import 'rename_song.dart';
import 'searchable_songs.dart';
import 'song_tile.dart';

enum _Action { playNext, favorite, addToPlaylist, rename }

/// Sve pjesme s mobitela, uz traženje dopuštenja kad ga nema.
class AllSongsView extends ConsumerWidget {
  const AllSongsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SongsGate(
    builder: (context, songs) {
      final l10n = AppLocalizations.of(context);
      final playback = ref.watch(playbackProvider);
      return ValueListenableBuilder(
        valueListenable: playback.currentSong,
        builder: (context, current, _) => SearchableSongs(
          songs: songs,
          header: _PlayAll(songs),
          itemBuilder: (context, song) => SongTile(
            song: song,
            playing: song.id == current?.id,
            // Nakon pronađene pjesme sviranje se nastavlja cijelim popisom.
            onTap: () => playback.playSongs(songs, index: songs.indexOf(song)),
            trailing: PopupMenuButton<_Action>(
              tooltip: l10n.more,
              onSelected: (action) => switch (action) {
                _Action.playNext => _playNext(context, playback, song),
                _Action.favorite =>
                  ref.read(playlistsProvider.notifier).toggleFavorite(song),
                _Action.addToPlaylist => showAddToPlaylist(context, song),
                _Action.rename => renameSong(context, ref, song),
              },
              itemBuilder: (_) => [
                for (final (action, icon, label) in [
                  (_Action.playNext, Icons.queue_play_next, l10n.playNext),
                  if (ref.read(playlistsProvider.notifier).isFavorite(song))
                    (_Action.favorite, Icons.favorite, l10n.removeFavorite)
                  else
                    (_Action.favorite, Icons.favorite_border, l10n.addFavorite),
                  (
                    _Action.addToPlaylist,
                    Icons.playlist_add,
                    l10n.addToPlaylist,
                  ),
                  (_Action.rename, Icons.edit_outlined, l10n.renameSong),
                ])
                  PopupMenuItem(
                    value: action,
                    child: Row(
                      spacing: 12,
                      children: [
                        Icon(icon),
                        Flexible(child: Text(label)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

void _playNext(BuildContext context, Playback playback, Song song) {
  unawaited(playback.playNext(song));
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).playsNext(song.title)),
      ),
    );
}

class _PlayAll extends ConsumerWidget {
  const _PlayAll(this.songs);

  final List<Song> songs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    void play({required bool shuffle}) {
      final playback = ref.read(playbackProvider)..setShuffle(shuffle);
      unawaited(playback.playSongs(songs));
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: () => play(shuffle: false),
              icon: const Icon(Icons.play_arrow),
              label: Text(l10n.playAll),
            ),
          ),
          Expanded(
            child: FilledButton.tonalIcon(
              onPressed: () => play(shuffle: true),
              icon: const Icon(Icons.shuffle),
              label: Text(l10n.shuffled),
            ),
          ),
        ],
      ),
    );
  }
}

/// Prikazuje sadržaj tek kad su pjesme učitane, a inače što treba napraviti.
class SongsGate extends ConsumerWidget {
  const SongsGate({super.key, required this.builder});

  final Widget Function(BuildContext context, List<Song> songs) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    switch (ref.watch(permissionProvider).value) {
      case null:
        return const SizedBox.shrink();
      case MusicPermission.denied:
        return MessageView(
          picture: const IllustrationView(Illustration.record),
          title: l10n.permissionTitle,
          body: l10n.permissionBody,
          action: l10n.permissionAllow,
          onAction: () => ref.read(permissionProvider.notifier).request(),
        );
      case MusicPermission.blocked:
        return MessageView(
          picture: const IllustrationView(Illustration.record),
          title: l10n.permissionTitle,
          body: l10n.permissionBlockedBody,
          action: l10n.permissionOpenSettings,
          onAction: () => ref.read(songLibraryProvider).openSettings(),
        );
      case MusicPermission.granted:
        break;
    }

    void reload() => ref.invalidate(songsProvider);
    return switch (ref.watch(songsProvider)) {
      AsyncValue(value: final songs?) when songs.isNotEmpty => builder(
        context,
        sortSongs(songs, ref.watch(songOrderProvider)),
      ),
      AsyncValue(isLoading: true) => const Center(
        child: CircularProgressIndicator(),
      ),
      AsyncValue(hasError: true) => MessageView(
        picture: const Icon(Icons.error_outline),
        title: l10n.loadErrorTitle,
        action: l10n.tryAgain,
        onAction: reload,
      ),
      _ => MessageView(
        picture: const Icon(Icons.music_off_outlined),
        title: l10n.noSongsTitle,
        body: l10n.noSongsBody,
        action: l10n.refresh,
        onAction: reload,
      ),
    };
  }
}
