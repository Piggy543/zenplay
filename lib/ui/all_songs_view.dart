import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../library/song.dart';
import '../library/song_library.dart';
import '../providers.dart';
import 'add_to_playlist.dart';
import 'message_view.dart';
import 'rename_song.dart';
import 'searchable_songs.dart';
import 'song_tile.dart';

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
          itemBuilder: (context, song) => SongTile(
            song: song,
            playing: song.id == current?.id,
            // Nakon pronađene pjesme sviranje se nastavlja cijelim popisom.
            onTap: () => playback.playSongs(songs, index: songs.indexOf(song)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: l10n.addToPlaylist,
                  visualDensity: VisualDensity.compact,
                  onPressed: () => showAddToPlaylist(context, song),
                  icon: const Icon(Icons.playlist_add),
                ),
                IconButton(
                  tooltip: l10n.renameSong,
                  visualDensity: VisualDensity.compact,
                  onPressed: () => renameSong(context, ref, song),
                  icon: const Icon(Icons.edit_outlined, size: 20),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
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
          icon: Icons.library_music_outlined,
          title: l10n.permissionTitle,
          body: l10n.permissionBody,
          action: l10n.permissionAllow,
          onAction: () => ref.read(permissionProvider.notifier).request(),
        );
      case MusicPermission.blocked:
        return MessageView(
          icon: Icons.library_music_outlined,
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
        songs,
      ),
      AsyncValue(isLoading: true) => const Center(
        child: CircularProgressIndicator(),
      ),
      AsyncValue(hasError: true) => MessageView(
        icon: Icons.error_outline,
        title: l10n.loadErrorTitle,
        action: l10n.tryAgain,
        onAction: reload,
      ),
      _ => MessageView(
        icon: Icons.music_off_outlined,
        title: l10n.noSongsTitle,
        body: l10n.noSongsBody,
        action: l10n.refresh,
        onAction: reload,
      ),
    };
  }
}
