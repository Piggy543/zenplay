import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../library/song.dart';
import '../providers.dart';
import 'format.dart';
import 'message_view.dart';

class SongList extends ConsumerWidget {
  const SongList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    void reload() => ref.invalidate(songsProvider);

    return switch (ref.watch(songsProvider)) {
      AsyncValue(value: final songs?) when songs.isNotEmpty => _Songs(songs),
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

class _Songs extends ConsumerWidget {
  const _Songs(this.songs);

  final List<Song> songs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final playback = ref.watch(playbackProvider);

    return ValueListenableBuilder(
      valueListenable: playback.currentSong,
      builder: (context, current, _) => ListView.builder(
        itemCount: songs.length + 1,
        itemBuilder: (context, row) {
          if (row == 0) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Text(
                '${l10n.allSongs} · ${l10n.songCount(songs.length)}',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            );
          }
          final index = row - 1;
          final song = songs[index];
          final selected = song.id == current?.id;
          return ListTile(
            selected: selected,
            leading: Icon(selected ? Icons.graphic_eq : Icons.music_note),
            title: Text(
              song.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              song.artist ?? l10n.unknownArtist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Text(formatDuration(song.duration)),
            onTap: () => playback.playSongs(songs, index),
          );
        },
      ),
    );
  }
}
