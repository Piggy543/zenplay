import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../library/song.dart';
import '../library/song_library.dart';
import '../library/song_order.dart';
import '../providers.dart';
import 'illustrations.dart';
import 'message_view.dart';
import 'player_screen.dart';
import 'searchable_list.dart';
import 'song_menu.dart';
import 'song_tile.dart';

/// Sve pjesme s mobitela, uz traženje dopuštenja kad ga nema.
class AllSongsView extends StatelessWidget {
  const AllSongsView({super.key});

  @override
  Widget build(BuildContext context) => SongsGate(
    builder: (context, songs) => SearchableSongs(
      songs: songs,
      header: PlayAll(songs),
      // Nakon pronađene pjesme sviranje se nastavlja cijelim popisom.
      itemBuilder: (context, song) => PlayableSong(songs, songs.indexOf(song)),
    ),
  );
}

/// Pjesma u popisu [songs]. Dodir pušta popis od nje, a ako već svira iz tog
/// popisa, otvara player.
class PlayableSong extends ConsumerWidget {
  const PlayableSong(this.songs, this.index, {super.key, this.title});

  final List<Song> songs;
  final int index;

  /// Naziv popisa; `null` za sve pjesme.
  final String? title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playback = ref.watch(playbackProvider);
    final song = songs[index];
    return ValueListenableBuilder(
      valueListenable: playback.currentSong,
      builder: (context, current, _) => SongTile(
        song: song,
        playing: song.id == current?.id,
        onTap: () =>
            song.id == current?.id && playback.playingFrom.value == title
            ? openPlayer(context)
            : playback.playSongs(songs, index: index, title: title),
        trailing: SongMenu(song),
      ),
    );
  }
}

class PlayAll extends ConsumerWidget {
  const PlayAll(this.songs, {super.key, this.title});

  final List<Song> songs;
  final String? title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    void play({required bool shuffle}) {
      final playback = ref.read(playbackProvider)..setShuffle(shuffle);
      unawaited(playback.playSongs(songs, title: title));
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
              label: _ButtonLabel(l10n.playAll),
            ),
          ),
          Expanded(
            child: FilledButton.tonalIcon(
              onPressed: () => play(shuffle: true),
              icon: const Icon(Icons.shuffle),
              label: _ButtonLabel(l10n.shuffled),
            ),
          ),
        ],
      ),
    );
  }
}

/// Uz velika slova se smanji, umjesto da se riječ prelomi.
class _ButtonLabel extends StatelessWidget {
  const _ButtonLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      FittedBox(fit: BoxFit.scaleDown, child: Text(text));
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
