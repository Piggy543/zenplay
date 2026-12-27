import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../library/artists.dart';
import 'all_songs_view.dart';
import 'cover.dart';
import 'mini_player.dart';
import 'searchable_list.dart';

String _artistName(AppLocalizations l10n, Artist artist) =>
    artist.name ?? l10n.unknownArtist;

class ArtistsView extends StatelessWidget {
  const ArtistsView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SongsGate(
      builder: (context, songs) => SearchableList(
        items: groupByArtist(songs),
        textOf: (artist) => _artistName(l10n, artist),
        hint: l10n.searchArtists,
        emptyTitle: l10n.searchArtistsEmpty,
        emptyBody: l10n.searchArtistsEmptyBody,
        builder: (context, artists, _) => ListView.builder(
          itemCount: artists.length,
          itemBuilder: (context, index) => _ArtistTile(artists[index]),
        ),
      ),
    );
  }
}

class _ArtistTile extends StatelessWidget {
  const _ArtistTile(this.artist);

  final Artist artist;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = _artistName(l10n, artist);
    return ListTile(
      leading: IconCover(
        // Boja ovisi o imenu, pa je uvijek ista.
        name.toLowerCase().codeUnits.fold(0, (sum, unit) => sum + unit),
        size: 44,
        icon: artist.name == null ? Icons.question_mark : Icons.person,
      ),
      title: Text(name),
      subtitle: Text(l10n.songCount(artist.songs.length)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => ArtistScreen(artist))),
    );
  }
}

class ArtistScreen extends ConsumerWidget {
  const ArtistScreen(this.artist, {super.key});

  /// Pjesme se uvijek čitaju iz trenutnog popisa, jer se mogu promijeniti.
  final Artist artist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final name = _artistName(l10n, artist);
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: SongsGate(
        builder: (context, all) {
          final songs = groupByArtist(all)
              .where(artist.isSame)
              .firstOrNull
              ?.songs;
          // Zadnja pjesma je obrisana ili preimenovana.
          if (songs == null) return Center(child: Text(l10n.noSongsTitle));
          return ListView.builder(
            itemCount: songs.length + 1,
            itemBuilder: (context, index) => index == 0
                ? PlayAll(songs, title: name)
                : PlayableSong(songs, index - 1, title: name),
          );
        },
      ),
      bottomNavigationBar: const SafeArea(child: MiniPlayer()),
    );
  }
}
