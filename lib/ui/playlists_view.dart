import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../playlists/playlists.dart';
import 'message_view.dart';
import 'name_dialog.dart';
import 'playlist_screen.dart';
import 'theme.dart';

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

class PlaylistsView extends ConsumerWidget {
  const PlaylistsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final playlists = ref.watch(playlistsProvider);
    if (playlists.isEmpty) {
      return MessageView(
        icon: Icons.queue_music,
        title: l10n.noPlaylistsTitle,
        body: l10n.noPlaylistsBody,
        action: l10n.newPlaylist,
        onAction: () => createPlaylist(context, ref),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      itemCount: playlists.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final playlist = playlists[index];
        return Material(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 4,
            ),
            leading: PlaylistCover(playlist.id),
            title: Text(
              playlist.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(l10n.songCount(playlist.songs.length)),
            onTap: () => openPlaylist(context, playlist.id),
          ),
        );
      },
    );
  }
}

class PlaylistCover extends StatelessWidget {
  const PlaylistCover(this.id, {super.key});

  final int id;

  @override
  Widget build(BuildContext context) => Container(
    width: 48,
    height: 48,
    decoration: BoxDecoration(
      color: coverColors[id % coverColors.length],
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Icon(Icons.queue_music, color: Colors.white),
  );
}
