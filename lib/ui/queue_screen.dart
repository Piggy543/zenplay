import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../providers.dart';
import 'song_tile.dart';

/// Pjesma koja svira i sve što dolazi nakon nje. Promjene ovdje vrijede samo
/// za trenutno sviranje, a playlista ostaje ista.
class QueueScreen extends ConsumerWidget {
  const QueueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final playback = ref.watch(playbackProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.queue)),
      body: ListenableBuilder(
        listenable: Listenable.merge([
          playback.currentSong,
          playback.upcoming,
          playback.repeat,
          playback.stopAfterCurrent,
        ]),
        builder: (context, _) {
          final current = playback.currentSong.value;
          final upcoming = playback.upcoming.value;
          return ReorderableListView.builder(
            buildDefaultDragHandles: false,
            header: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (current != null)
                  SongTile(song: current, playing: true, onTap: null),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                  child: Text(
                    upcoming.isEmpty ? l10n.queueEmpty : l10n.queueNext,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            footer: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                playback.stopAfterCurrent.value
                    ? l10n.queueStops
                    : (playback.repeat.value ? l10n.queueRepeats : ''),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            itemCount: upcoming.length,
            onReorderItem: playback.moveUpcoming,
            itemBuilder: (context, index) => SongTile(
              // Ista pjesma može biti u redu više puta.
              key: ValueKey((
                upcoming[index].id,
                upcoming
                    .take(index)
                    .where((song) => song.id == upcoming[index].id)
                    .length,
              )),
              song: upcoming[index],
              onTap: () => playback.skipToUpcoming(index),
              leading: ReorderableDragStartListener(
                index: index,
                child: const SizedBox(
                  width: 36,
                  height: 48,
                  child: Icon(Icons.drag_handle),
                ),
              ),
              trailing: IconButton(
                tooltip: l10n.removeFromQueue,
                onPressed: () => playback.removeUpcoming(index),
                icon: const Icon(Icons.close),
              ),
            ),
          );
        },
      ),
    );
  }
}
