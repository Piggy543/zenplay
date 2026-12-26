import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../library/song.dart';
import '../library/song_search.dart';

/// Popis pjesama s poljem za pretragu iznad njega.
class SearchableSongs extends StatefulWidget {
  const SearchableSongs({
    super.key,
    required this.songs,
    required this.itemBuilder,
  });

  final List<Song> songs;
  final Widget Function(BuildContext context, Song song) itemBuilder;

  @override
  State<SearchableSongs> createState() => _SearchableSongsState();
}

class _SearchableSongsState extends State<SearchableSongs> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ValueListenableBuilder(
      valueListenable: _query,
      builder: (context, query, _) {
        final found = searchSongs(widget.songs, query.text);
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                controller: _query,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l10n.searchSongs,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: query.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: l10n.clearSearch,
                          onPressed: _query.clear,
                          icon: const Icon(Icons.close),
                        ),
                ),
                onTapOutside: (_) => FocusScope.of(context).unfocus(),
              ),
            ),
            Expanded(
              child: found.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(l10n.searchEmpty),
                    )
                  : ListView.builder(
                      // Novi rezultati počinju od vrha.
                      key: ValueKey(query.text),
                      itemCount: found.length,
                      itemBuilder: (context, index) =>
                          widget.itemBuilder(context, found[index]),
                    ),
            ),
          ],
        );
      },
    );
  }
}
