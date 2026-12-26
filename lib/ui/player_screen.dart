import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/playback.dart';
import '../l10n/app_localizations.dart';
import '../library/song.dart';
import '../providers.dart';
import 'play_button.dart';
import 'sliding_text.dart';
import 'song_progress.dart';
import 'timer_screen.dart';

class PlayerScreen extends ConsumerWidget {
  const PlayerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final playback = ref.watch(playbackProvider);
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: ValueListenableBuilder(
          valueListenable: playback.playingFrom,
          builder: (context, title, _) => Text(
            title ?? l10n.allSongs,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      ),
      body: SafeArea(
        child: ValueListenableBuilder(
          valueListenable: playback.currentSong,
          builder: (context, song, _) => song == null
              ? const SizedBox.shrink()
              : _Player(playback: playback, song: song),
        ),
      ),
    );
  }
}

class _Player extends StatelessWidget {
  const _Player({required this.playback, required this.song});

  final Playback playback;
  final Song song;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // Na nižim ekranima ploča se smanji, da opcije ostanu vidljive.
    final record = (MediaQuery.sizeOf(context).height - 560).clamp(88.0, 200.0);
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      children: [
        Center(child: _Record(record)),
        const SizedBox(height: 20),
        ValueListenableBuilder(
          valueListenable: playback.isPlaying,
          builder: (context, playing, _) => SlidingText(
            song.title,
            sliding: playing,
            style: theme.textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          song.artist ?? l10n.unknownArtist,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 8),
        SongProgress(
          key: ValueKey(song.uri),
          playback: playback,
          duration: song.duration,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 20,
          children: [
            IconButton(
              tooltip: l10n.previousSong,
              iconSize: 32,
              onPressed: playback.skipToPrevious,
              icon: const Icon(Icons.skip_previous),
            ),
            PlayButton(playback, large: true),
            IconButton(
              tooltip: l10n.nextSong,
              iconSize: 32,
              onPressed: playback.skipToNext,
              icon: const Icon(Icons.skip_next),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _ModeSwitch(
          value: playback.shuffle,
          onChanged: playback.setShuffle,
          off: (Icons.arrow_forward, l10n.inOrder),
          on: (Icons.shuffle, l10n.shuffled),
        ),
        const SizedBox(height: 8),
        _ModeSwitch(
          value: playback.repeat,
          onChanged: playback.setRepeat,
          off: (Icons.looks_one_outlined, l10n.once),
          on: (Icons.repeat, l10n.repeating),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder(
          valueListenable: playback.stopAfterCurrent,
          builder: (context, value, _) => SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.stop_circle_outlined),
            title: Text(l10n.stopAfterThisSong),
            value: value,
            onChanged: playback.setStopAfterCurrent,
          ),
        ),
        const _TimerTile(),
      ],
    );
  }
}

/// Dva načina jedan uz drugi, da se uvijek vidi i onaj koji nije odabran.
class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({
    required this.value,
    required this.onChanged,
    required this.off,
    required this.on,
  });

  final ValueListenable<bool> value;
  final ValueChanged<bool> onChanged;
  final (IconData, String) off;
  final (IconData, String) on;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: value,
    builder: (context, selected, _) => SizedBox(
      width: double.infinity,
      child: SegmentedButton<bool>(
        showSelectedIcon: false,
        segments: [
          for (final (key, (icon, label)) in [(false, off), (true, on)])
            ButtonSegment(value: key, icon: Icon(icon), label: Text(label)),
        ],
        selected: {selected},
        onSelectionChanged: (selection) => onChanged(selection.single),
      ),
    ),
  );
}

class _TimerTile extends ConsumerWidget {
  const _TimerTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.timer_outlined),
      title: Text(l10n.timer),
      trailing: TimerCountdown(
        builder: (context, remaining) => Text(
          remaining == null ? l10n.timerOff : l10n.timerRemaining(remaining),
          style: theme.textTheme.labelLarge?.copyWith(
            color: remaining == null
                ? theme.colorScheme.onSurfaceVariant
                : theme.colorScheme.tertiary,
          ),
        ),
      ),
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const TimerScreen())),
    );
  }
}

/// Crtež ploče umjesto slike albuma.
class _Record extends StatelessWidget {
  const _Record(this.size);

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(24),
      ),
      alignment: Alignment.center,
      child: CircleAvatar(
        radius: size * 0.3,
        backgroundColor: colors.primary,
        child: CircleAvatar(
          radius: size * 0.08,
          backgroundColor: colors.surface,
        ),
      ),
    );
  }
}
