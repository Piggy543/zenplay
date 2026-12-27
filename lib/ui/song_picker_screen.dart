import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../library/song.dart';
import '../playlists/playlist.dart';
import 'all_songs_view.dart';
import 'searchable_songs.dart';
import 'song_tile.dart';

/// Označavanje pjesama za playlistu. Vraća novi sadržaj playliste: postojeće
/// pjesme zadržavaju redoslijed, a nove dolaze na kraj.
class SongPickerScreen extends StatefulWidget {
  const SongPickerScreen({super.key, required this.selected});

  final List<Song> selected;

  @override
  State<SongPickerScreen> createState() => _SongPickerScreenState();
}

class _SongPickerScreenState extends State<SongPickerScreen> {
  late final List<Song> _selected = [...widget.selected];

  /// Izlazak bez spremanja odbacio bi odabir.
  Future<void> _confirmLeaving() async {
    final save = await showDialog<bool>(
      context: context,
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        return AlertDialog(
          title: Text(l10n.saveSelectionQuestion),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.discard),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.save),
            ),
          ],
        );
      },
    );
    if (save != null && mounted) {
      Navigator.pop(context, save ? _selected : null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope<List<Song>>(
      canPop: listEquals(_selected, widget.selected),
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _confirmLeaving();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.chooseSongs),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilledButton(
                onPressed: () => Navigator.pop(context, _selected),
                child: Text(l10n.save),
              ),
            ),
          ],
        ),
        body: SongsGate(
          builder: (context, songs) {
            final finder = SongFinder(songs);
            // Broj pjesme na mobitelu i njezino mjesto među označenima.
            final chosen = {
              for (final (index, saved) in _selected.indexed)
                finder.findOnDevice(saved)?.id: index,
            };
            return SearchableSongs(
              songs: songs,
              itemBuilder: (context, song) {
                final position = chosen[song.id];
                void toggle() => setState(
                  () => position == null
                      ? _selected.add(song)
                      : _selected.removeAt(position),
                );
                return SongTile(
                  song: song,
                  onTap: toggle,
                  leading: Checkbox(
                    value: position != null,
                    onChanged: (_) => toggle(),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
