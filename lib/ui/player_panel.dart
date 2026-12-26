import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/playback.dart';
import '../l10n/app_localizations.dart';
import '../library/song.dart';
import '../providers.dart';
import 'format.dart';

/// Kontrole pri dnu ekrana. Skrivene su dok se ne odabere prva pjesma.
class PlayerPanel extends ConsumerWidget {
  const PlayerPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playback = ref.watch(playbackProvider);
    return ValueListenableBuilder(
      valueListenable: playback.currentSong,
      builder: (context, song, _) =>
          song == null ? const SizedBox.shrink() : _Panel(playback, song),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel(this.playback, this.song);

  final Playback playback;
  final Song song;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Material(
      color: colors.surfaceContainer,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                song.title,
                style: theme.textTheme.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                song.artist ?? l10n.unknownArtist,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              _Progress(
                key: ValueKey(song.uri),
                playback: playback,
                duration: song.duration,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 16,
                children: [
                  IconButton(
                    tooltip: l10n.previousSong,
                    onPressed: playback.skipToPrevious,
                    icon: const Icon(Icons.skip_previous),
                  ),
                  ValueListenableBuilder(
                    valueListenable: playback.isPlaying,
                    builder: (context, playing, _) => IconButton.filled(
                      tooltip: playing ? l10n.pause : l10n.play,
                      iconSize: 36,
                      onPressed: playing ? playback.pause : playback.play,
                      icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.nextSong,
                    onPressed: playback.skipToNext,
                    icon: const Icon(Icons.skip_next),
                  ),
                ],
              ),
              ValueListenableBuilder(
                valueListenable: playback.stopAfterCurrent,
                builder: (context, value, _) => SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.stopAfterThisSong),
                  value: value,
                  onChanged: playback.setStopAfterCurrent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Progress extends StatefulWidget {
  const _Progress({super.key, required this.playback, required this.duration});

  final Playback playback;
  final Duration duration;

  @override
  State<_Progress> createState() => _ProgressState();
}

class _ProgressState extends State<_Progress> {
  /// Mjesto pod prstom; pjesma se premota tek kad korisnik pusti klizač.
  double? _dragged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final max = widget.duration.inMilliseconds.toDouble();

    return StreamBuilder(
      stream: widget.playback.position,
      builder: (context, snapshot) {
        final played = (snapshot.data ?? Duration.zero).inMilliseconds;
        final value = (_dragged ?? played.toDouble()).clamp(0.0, max);
        final shown = Duration(milliseconds: value.round());
        return Column(
          children: [
            Slider(
              value: value,
              max: max,
              activeColor: colors.tertiary,
              semanticFormatterCallback: (value) =>
                  '${AppLocalizations.of(context).songPosition}: '
                  '${formatDuration(Duration(milliseconds: value.round()))}',
              onChanged: max == 0
                  ? null
                  : (value) => setState(() => _dragged = value),
              onChangeEnd: (value) async {
                await widget.playback.seek(
                  Duration(milliseconds: value.round()),
                );
                if (mounted) setState(() => _dragged = null);
              },
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(formatDuration(shown)),
                  Text(formatDuration(widget.duration)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
