import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/playback.dart';
import '../l10n/app_localizations.dart';
import '../library/song.dart';
import '../playlists/playlists.dart';
import '../providers.dart';
import 'cover.dart';
import 'play_button.dart';
import 'queue_screen.dart';
import 'sliding_text.dart';
import 'song_progress.dart';
import 'timer_screen.dart';

Future<void> openPlayer(BuildContext context) =>
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const PlayerScreen()));

class PlayerScreen extends ConsumerWidget {
  const PlayerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final playback = ref.watch(playbackProvider);
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.65],
          colors: [
            Color.lerp(colors.surface, colors.primary, 0.28)!,
            colors.surface,
          ],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          centerTitle: true,
          actions: [
            const _FavoriteButton(),
            IconButton(
              tooltip: l10n.queue,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const QueueScreen()),
              ),
              icon: const Icon(Icons.queue_music),
            ),
          ],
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
    final screen = MediaQuery.sizeOf(context);
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final options = [
      ListenableBuilder(
        listenable: Listenable.merge([
          playback.stopAfterCurrent,
          playback.stopAfterEach,
        ]),
        builder: (context, _) {
          final value = playback.stopAfterCurrent.value;
          return MergeSemantics(
            child: Semantics(
              toggled: value,
              child: _Option(
                icon: Icons.stop_circle_outlined,
                title: l10n.stopAfterThisSong,
                state: !value
                    ? l10n.optionOff
                    : playback.stopAfterEach.value
                    ? l10n.optionAlways
                    : l10n.optionOn,
                active: value,
                onTap: () => playback.setStopAfterCurrent(!value),
              ),
            ),
          );
        },
      ),
      TimerCountdown(
        builder: (context, remaining) => _Option(
          icon: Icons.timer_outlined,
          title: l10n.timer,
          state: remaining == null
              ? l10n.optionOff
              : l10n.timerRemaining(remaining),
          active: remaining != null,
          onTap: () => openTimer(context),
        ),
      ),
    ];
    final controls = [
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
        spacing: 8,
        children: [
          _ModeButton(
            icon: Icons.shuffle,
            label: l10n.shuffled,
            value: playback.shuffle,
            onChanged: playback.setShuffle,
          ),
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
          _ModeButton(
            icon: Icons.repeat,
            label: l10n.repeating,
            value: playback.repeat,
            onChanged: playback.setRepeat,
          ),
        ],
      ),
      const SizedBox(height: 4),
      ListenableBuilder(
        listenable: Listenable.merge([playback.shuffle, playback.repeat]),
        builder: (context, _) => Text(
          [
            playback.shuffle.value ? l10n.shuffled : l10n.inOrder,
            playback.repeat.value ? l10n.repeating : l10n.once,
          ].join(' · '),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      ),
      const SizedBox(height: 20),
      // Uz velika slova dvije pločice jedna uz drugu lome riječi.
      if (largeText)
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: options,
        )
      else
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [for (final option in options) Expanded(child: option)],
          ),
        ),
    ];
    if (screen.width > screen.height) {
      return Row(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, area) => Center(
                child: SongCover(
                  song,
                  size: (area.biggest.shortestSide - 48).clamp(104.0, 300.0),
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(8, 8, 24, 16),
              children: controls,
            ),
          ),
        ],
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      children: [
        // Na nižim ekranima slika se smanji, da opcije ostanu vidljive.
        Center(
          child: SongCover(
            song,
            size: (screen.height - 540).clamp(104.0, 300.0),
          ),
        ),
        const SizedBox(height: 28),
        ...controls,
      ],
    );
  }
}

class _FavoriteButton extends ConsumerWidget {
  const _FavoriteButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    ref.watch(playlistsProvider);
    final playlists = ref.read(playlistsProvider.notifier);
    return ValueListenableBuilder(
      valueListenable: ref.watch(playbackProvider).currentSong,
      builder: (context, song, _) {
        if (song == null) return const SizedBox.shrink();
        final favorite = playlists.isFavorite(song);
        return IconButton(
          tooltip: favorite ? l10n.removeFavorite : l10n.addFavorite,
          color: favorite ? Theme.of(context).colorScheme.tertiary : null,
          onPressed: () => playlists.toggleFavorite(song),
          icon: Icon(favorite ? Icons.favorite : Icons.favorite_border),
        );
      },
    );
  }
}

/// Način sviranja kao ikona; uključen je roza.
class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final ValueListenable<bool> value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: value,
    builder: (context, selected, _) {
      final button = selected ? IconButton.filledTonal : IconButton.new;
      return button(
        tooltip: label,
        isSelected: selected,
        color: selected ? Theme.of(context).colorScheme.tertiary : null,
        onPressed: () => onChanged(!selected),
        icon: Icon(icon),
      );
    },
  );
}

/// Pločica s opcijom zaustavljanja.
class _Option extends StatelessWidget {
  const _Option({
    required this.icon,
    required this.title,
    required this.state,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String state;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Material(
      color: active ? colors.secondaryContainer : colors.surfaceContainer,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            spacing: 12,
            children: [
              Icon(icon, color: active ? colors.tertiary : colors.primary),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.labelLarge),
                    Text(
                      state,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: active ? colors.tertiary : null,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
