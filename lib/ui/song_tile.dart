import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../library/song.dart';
import 'format.dart';

class SongTile extends StatelessWidget {
  const SongTile({
    super.key,
    required this.song,
    required this.onTap,
    this.playing = false,
    this.missing = false,
    this.leading,
    this.trailing,
  });

  final Song song;
  final VoidCallback? onTap;
  final bool playing;

  /// Datoteke više nema na mobitelu.
  final bool missing;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final artist = song.artist ?? l10n.unknownArtist;
    final icon = missing
        ? Icons.music_off_outlined
        : (playing ? Icons.graphic_eq : Icons.music_note);
    return ListTile(
      enabled: !missing,
      selected: playing,
      contentPadding: const EdgeInsets.only(left: 16, right: 4),
      leading: leading ?? Icon(icon),
      title: Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        missing
            ? l10n.songMissing
            : '$artist · ${formatDuration(song.duration)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: trailing,
      onTap: onTap,
    );
  }
}
