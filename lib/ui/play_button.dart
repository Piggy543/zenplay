import 'package:material_ui/material_ui.dart';

import '../audio/playback.dart';
import '../l10n/app_localizations.dart';

class PlayButton extends StatelessWidget {
  const PlayButton(this.playback, {super.key, this.large = false});

  final Playback playback;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ValueListenableBuilder(
      valueListenable: playback.isPlaying,
      builder: (context, playing, _) {
        final tooltip = playing ? l10n.pause : l10n.play;
        final onPressed = playing ? playback.pause : playback.play;
        final icon = Icon(playing ? Icons.pause : Icons.play_arrow);
        return large
            ? IconButton.filled(
                tooltip: tooltip,
                iconSize: 40,
                padding: const EdgeInsets.all(14),
                onPressed: onPressed,
                icon: icon,
              )
            : IconButton(
                tooltip: tooltip,
                color: Theme.of(context).colorScheme.tertiary,
                onPressed: onPressed,
                icon: icon,
              );
      },
    );
  }
}
