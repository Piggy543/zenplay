import '../library/song.dart';

/// Broj playliste s omiljenim pjesmama. Njezin naziv ovisi o jeziku aplikacije.
const favoritesId = 0;

class Playlist {
  const Playlist({
    required this.id,
    required this.name,
    this.songs = const [],
    this.stopAfterEach = false,
  });

  factory Playlist.fromMap(Map<String, Object?> map) => Playlist(
    id: map['id']! as int,
    name: map['name']! as String,
    songs: [
      for (final song in map['songs']! as List<Object?>)
        Song.fromMap(song! as Map<Object?, Object?>),
    ],
    stopAfterEach: map['stopAfterEach'] as bool? ?? false,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'songs': [for (final song in songs) song.toMap()],
    if (stopAfterEach) 'stopAfterEach': true,
  };

  Playlist copyWith({String? name, List<Song>? songs, bool? stopAfterEach}) =>
      Playlist(
        id: id,
        name: name ?? this.name,
        songs: songs ?? this.songs,
        stopAfterEach: stopAfterEach ?? this.stopAfterEach,
      );

  bool get isFavorites => id == favoritesId;

  final int id;
  final String name;

  /// Podaci o pjesmama u trenutku dodavanja. Za sviranje se uspoređuju s
  /// pjesmama koje su trenutno na mobitelu, vidi [findOnDevice].
  final List<Song> songs;

  /// Dok ova playlista svira, glazba staje nakon svake pjesme.
  final bool stopAfterEach;
}

/// Omiljene su uvijek prva playlista, iako se spremaju tek s prvom pjesmom.
List<Playlist> withFavorites(List<Playlist> playlists) => [
  if (!playlists.any((list) => list.isFavorites))
    const Playlist(id: favoritesId, name: ''),
  ...playlists,
];

/// Traži spremljenu pjesmu među pjesmama na mobitelu.
///
/// Android nakon ponovnog kopiranja datoteke dodijeli novi broj, a stari može
/// dati drugoj pjesmi. Zato prednost imaju naslov, izvođač i trajanje.
class SongFinder {
  SongFinder(Iterable<Song> onDevice) {
    for (final song in onDevice) {
      _byId[song.id] = song;
      _byTags.putIfAbsent(_tags(song), () => song);
    }
  }

  final Map<int, Song> _byId = {};
  final Map<Object, Song> _byTags = {};

  static Object _tags(Song song) =>
      (song.fileTitle, song.artist, song.duration);

  /// `null` ako datoteke više nema.
  Song? findOnDevice(Song saved) {
    final sameId = _byId[saved.id];
    if (sameId != null && _tags(sameId) == _tags(saved)) return sameId;
    return _byTags[_tags(saved)] ?? sameId;
  }
}
