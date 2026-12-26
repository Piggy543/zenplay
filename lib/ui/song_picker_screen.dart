import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../library/song.dart';
import '../playlists/playlist.dart';
import 'all_songs_view.dart';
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
  String _search = '';

  bool _matches(Song song) =>
      song.title.toLowerCase().contains(_search) ||
      (song.artist?.toLowerCase().contains(_search) ?? false);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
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
          final shown = songs.where(_matches).toList();
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: l10n.searchSongs,
                    prefixIcon: const Icon(Icons.search),
                  ),
                  onChanged: (text) =>
                      setState(() => _search = text.trim().toLowerCase()),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: shown.length,
                  itemBuilder: (context, row) {
                    final song = shown[row];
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
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
