import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../library/song.dart';
import '../library/song_library.dart';
import '../playlists/playlist.dart';
import '../playlists/playlists.dart';
import '../providers.dart';
import 'cover.dart';
import 'drag_handle.dart';
import 'format.dart';
import 'illustrations.dart';
import 'message_view.dart';
import 'name_dialog.dart';
import 'playlist_screen.dart';

/// Izrađuje playlistu i odmah je otvara, da se u nju dodaju pjesme.
Future<void> createPlaylist(BuildContext context, WidgetRef ref) async {
  final name = await showNameDialog(
    context,
    title: AppLocalizations.of(context).newPlaylist,
  );
  if (name == null || !context.mounted) return;
  final id = ref.read(playlistsProvider.notifier).create(name);
  await openPlaylist(context, id);
}

Future<void> openPlaylist(BuildContext context, int id) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => PlaylistScreen(playlistId: id)));

/// Pušta playlistu bez otvaranja. Kad to ne može, otvori je, jer ondje piše
/// što nedostaje: dopuštenje, popis pjesama ili same datoteke.
Future<void> _play(
  BuildContext context,
  WidgetRef ref,
  Playlist playlist,
) async {
  final playback = ref.read(playbackProvider);
  final title = playlistName(AppLocalizations.of(context), playlist);
  var songs = const <Song>[];
  final permission = await ref.read(permissionProvider.future);
  if (!context.mounted) return;
  if (permission == MusicPermission.granted) {
    try {
      final finder = SongFinder(await ref.read(songsProvider.future));
      songs = playlist.songs.map(finder.findOnDevice).nonNulls.toList();
    } on Exception catch (error) {
      debugPrint('Popis pjesama nije učitan: $error');
    }
  }
  if (songs.isNotEmpty) {
    await playback.playSongs(
      songs,
      title: title,
      stopAfterEach: playlist.stopAfterEach,
    );
  } else if (context.mounted) {
    await openPlaylist(context, playlist.id);
  }
}

class PlaylistsView extends ConsumerWidget {
  const PlaylistsView({super.key, this.reordering = false});

  /// Umjesto otvaranja, playliste se povlače na novo mjesto.
  final bool reordering;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final playlists = withFavorites(ref.watch(playlistsProvider));
    // Uz same omiljene ostaje mjesta za uputu.
    if (playlists.length == 1) {
      return CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            sliver: SliverToBoxAdapter(child: _PlaylistCard(playlists.single)),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: MessageView(
              picture: const IllustrationView(Illustration.playlists),
              title: l10n.noPlaylistsTitle,
              body: l10n.noPlaylistsBody,
              action: l10n.newPlaylist,
              onAction: () => createPlaylist(context, ref),
            ),
          ),
        ],
      );
    }
    const gap = EdgeInsets.only(bottom: 8);
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      header: Padding(
        padding: gap,
        child: _PlaylistCard(playlists.first, enabled: !reordering),
      ),
      itemCount: playlists.length - 1,
      onReorderItem: ref.read(playlistsProvider.notifier).movePlaylist,
      itemBuilder: (_, index) {
        final playlist = playlists[index + 1];
        return Padding(
          key: ValueKey(playlist.id),
          padding: gap,
          child: _PlaylistCard(
            playlist,
            enabled: !reordering,
            handle: reordering ? DragHandle(index) : null,
          ),
        );
      },
    );
  }
}

class _PlaylistCard extends ConsumerWidget {
  const _PlaylistCard(this.playlist, {this.enabled = true, this.handle});

  final Playlist playlist;

  /// Isključeno dok se mijenja redoslijed.
  final bool enabled;
  final Widget? handle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final cover = playlist.isFavorites
        ? const IconCover(1, size: 56, icon: Icons.favorite)
        : IconCover(playlist.id, size: 56, icon: Icons.queue_music);
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        leading: handle == null
            ? cover
            : Row(mainAxisSize: MainAxisSize.min, children: [handle!, cover]),
        title: Text(
          playlistName(l10n, playlist),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          [
            l10n.songCount(playlist.songs.length),
            if (playlist.songs.isNotEmpty)
              formatTotal(
                l10n,
                playlist.songs.fold(
                  Duration.zero,
                  (total, song) => total + song.duration,
                ),
              ),
          ].join(' · '),
        ),
        trailing: playlist.songs.isEmpty || !enabled
            ? null
            : IconButton.filledTonal(
                tooltip: l10n.playPlaylist,
                onPressed: () => _play(context, ref, playlist),
                icon: const Icon(Icons.play_arrow),
              ),
        onTap: enabled ? () => openPlaylist(context, playlist.id) : null,
      ),
    );
  }
}
