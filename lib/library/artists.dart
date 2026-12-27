import 'song.dart';
import 'song_order.dart';

/// Izvođač i njegove pjesme, redom kojim su bile u popisu.
class Artist {
  Artist(this.name);

  /// `null` za pjesme kojima se izvođač ne zna.
  final String? name;
  final List<Song> songs = [];

  bool isSame(Artist other) => _key(name) == _key(other.name);
}

/// Izvođači po abecedi, a pjesme bez izvođača na kraju.
List<Artist> groupByArtist(List<Song> songs) {
  final artists = <String?, Artist>{};
  for (final song in songs) {
    final name = artistOf(song);
    artists.putIfAbsent(_key(name), () => Artist(name)).songs.add(song);
  }
  final unknown = artists.remove(null);
  final keys = {
    for (final artist in artists.values) artist: sortKey(artist.name!),
  };
  return [
    ...artists.values.toList()..sort((a, b) => keys[a]!.compareTo(keys[b]!)),
    ?unknown,
  ];
}

/// Velika slova nisu važna, jer isti izvođač zna biti različito upisan.
String? _key(String? name) => name?.toLowerCase();
