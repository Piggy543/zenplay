import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../library/song.dart';
import '../playlists/playlists.dart';
import 'name_dialog.dart';

/// Nudi postojeće playliste i izradu nove.
Future<void> showAddToPlaylist(BuildContext context, Song song) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = AppLocalizations.of(context);
  final name = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _PlaylistSheet(song),
  );
  if (name != null) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.addedToPlaylist(name))));
  }
}

class _PlaylistSheet extends ConsumerWidget {
  const _PlaylistSheet(this.song);

  final Song song;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final playlists = ref.read(playlistsProvider.notifier);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.6,
        ),
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                l10n.addToPlaylist,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.add),
              title: Text(l10n.newPlaylist),
              onTap: () async {
                final name = await showNameDialog(
                  context,
                  title: l10n.newPlaylist,
                );
                if (name == null) return;
                playlists.create(name, songs: [song]);
                if (context.mounted) Navigator.pop(context, name);
              },
            ),
            for (final playlist in ref.watch(playlistsProvider))
              if (!playlist.isFavorites)
                ListTile(
                  leading: const Icon(Icons.queue_music),
                  title: Text(playlist.name),
                  subtitle: Text(l10n.songCount(playlist.songs.length)),
                  onTap: () {
                    playlists.addSong(playlist.id, song);
                    Navigator.pop(context, playlist.name);
                  },
                ),
          ],
        ),
      ),
    );
  }
}
