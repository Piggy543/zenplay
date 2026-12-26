import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../providers.dart';
import 'play_button.dart';
import 'player_screen.dart';
import 'sliding_text.dart';

/// Traka pri dnu. Skrivena je dok se ne odabere prva pjesma.
class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final playback = ref.watch(playbackProvider);
    return ValueListenableBuilder(
      valueListenable: playback.currentSong,
      builder: (context, song, _) {
        if (song == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          child: Material(
            color: colors.surfaceContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: colors.primary),
            ),
            clipBehavior: Clip.antiAlias,
            child: Semantics(
              hint: l10n.openPlayer,
              child: ListTile(
                contentPadding: const EdgeInsets.only(left: 16, right: 4),
                title: ValueListenableBuilder(
                  valueListenable: playback.isPlaying,
                  builder: (context, playing, _) =>
                      SlidingText(song.title, sliding: playing),
                ),
                subtitle: Text(
                  song.artist ?? l10n.unknownArtist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PlayButton(playback),
                    IconButton(
                      tooltip: l10n.nextSong,
                      onPressed: playback.skipToNext,
                      icon: const Icon(Icons.skip_next),
                    ),
                  ],
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const PlayerScreen()),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
