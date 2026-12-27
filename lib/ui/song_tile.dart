import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../library/song.dart';
import 'cover.dart';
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

  /// Ispred slike, npr. kvačica ili ručka za premještanje.
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final details = [?song.artist, formatDuration(song.duration)].join(' · ');
    final cover = missing
        ? const SizedBox.square(
            dimension: 44,
            child: Icon(Icons.music_off_outlined),
          )
        : SongCover(song, size: 44, playing: playing);
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      enabled: !missing,
      selected: playing,
      selectedColor: colors.tertiary,
      selectedTileColor: colors.tertiary.withValues(alpha: 0.06),
      contentPadding: EdgeInsets.only(left: leading == null ? 16 : 8, right: 4),
      leading: leading == null
          ? cover
          : Row(mainAxisSize: MainAxisSize.min, children: [leading!, cover]),
      title: Text(song.title),
      subtitle: Text(
        missing ? l10n.songMissing : details,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: trailing,
      onTap: onTap,
    );
  }
}
