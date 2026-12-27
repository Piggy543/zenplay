import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/playback.dart';
import '../l10n/app_localizations.dart';
import '../library/song.dart';
import '../providers.dart';
import 'cover.dart';
import 'play_button.dart';
import 'player_screen.dart';
import 'sliding_text.dart';
import 'timer_screen.dart';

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
            color: colors.secondaryContainer,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Semantics(
              hint: l10n.openPlayer,
              child: Stack(
                alignment: Alignment.bottomLeft,
                children: [
                  ListTile(
                    contentPadding: const EdgeInsets.only(left: 12, right: 4),
                    leading: SongCover(song, size: 44),
                    title: ValueListenableBuilder(
                      valueListenable: playback.isPlaying,
                      builder: (context, playing, _) =>
                          SlidingText(song.title, sliding: playing),
                    ),
                    subtitle: TimerCountdown(
                      builder: (context, remaining) => Text.rich(
                        TextSpan(
                          children: [
                            // Vrijeme je prvo, da ga dugo ime ne istisne.
                            if (remaining != null)
                              TextSpan(
                                text: '${l10n.stopsIn(remaining)}  ·  ',
                                style: TextStyle(color: colors.tertiary),
                              ),
                            TextSpan(text: song.artist ?? l10n.unknownArtist),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TimerCountdown(
                          builder: (context, remaining) => IconButton(
                            tooltip: l10n.timer,
                            color: remaining == null ? null : colors.tertiary,
                            onPressed: () => openTimer(context),
                            icon: const Icon(Icons.timer_outlined),
                          ),
                        ),
                        PlayButton(playback),
                        IconButton(
                          tooltip: l10n.nextSong,
                          onPressed: playback.skipToNext,
                          icon: const Icon(Icons.skip_next),
                        ),
                      ],
                    ),
                    onTap: () => openPlayer(context),
                  ),
                  _Progress(playback, song),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Tanka crta napretka na dnu trake.
class _Progress extends StatelessWidget {
  const _Progress(this.playback, this.song);

  final Playback playback;
  final Song song;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: StreamBuilder(
      stream: playback.position,
      builder: (context, snapshot) {
        final played = snapshot.data ?? Duration.zero;
        final total = song.duration.inMilliseconds;
        return FractionallySizedBox(
          widthFactor: total == 0
              ? 0
              : (played.inMilliseconds / total).clamp(0.0, 1.0),
          child: SizedBox(
            height: 3,
            child: ColoredBox(color: Theme.of(context).colorScheme.tertiary),
          ),
        );
      },
    ),
  );
}
