import '../library/song.dart';

class Playlist {
  const Playlist({required this.id, required this.name, this.songs = const []});

  factory Playlist.fromMap(Map<String, Object?> map) => Playlist(
    id: map['id']! as int,
    name: map['name']! as String,
    songs: [
      for (final song in map['songs']! as List<Object?>)
        Song.fromMap(song! as Map<Object?, Object?>),
    ],
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'songs': [for (final song in songs) song.toMap()],
  };

  Playlist copyWith({String? name, List<Song>? songs}) =>
      Playlist(id: id, name: name ?? this.name, songs: songs ?? this.songs);

  final int id;
  final String name;

  /// Podaci o pjesmama u trenutku dodavanja. Za sviranje se uspoređuju s
  /// pjesmama koje su trenutno na mobitelu, vidi [findOnDevice].
  final List<Song> songs;
}

/// Traži spremljenu pjesmu među pjesmama na mobitelu.
///
/// Android nakon premještanja ili ponovnog kopiranja datoteke dodijeli novi
/// broj, pa se tada pjesma prepoznaje po naslovu, izvođaču i trajanju.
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
  Song? findOnDevice(Song saved) => _byId[saved.id] ?? _byTags[_tags(saved)];
}
