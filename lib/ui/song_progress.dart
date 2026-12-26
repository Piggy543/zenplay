import 'package:material_ui/material_ui.dart';

import '../audio/playback.dart';
import '../l10n/app_localizations.dart';
import 'format.dart';

class SongProgress extends StatefulWidget {
  const SongProgress({
    super.key,
    required this.playback,
    required this.duration,
  });

  final Playback playback;
  final Duration duration;

  @override
  State<SongProgress> createState() => _SongProgressState();
}

class _SongProgressState extends State<SongProgress> {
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
