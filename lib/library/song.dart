class Song {
  const Song({
    required this.id,
    required this.uri,
    required this.title,
    this.artist,
    this.album,
    this.duration = Duration.zero,
  });

  factory Song.fromMap(Map<Object?, Object?> map) => Song(
    id: map['id']! as int,
    uri: Uri.parse(map['uri']! as String),
    title: map['title'] as String? ?? '',
    artist: map['artist'] as String?,
    album: map['album'] as String?,
    duration: Duration(milliseconds: map['durationMs'] as int? ?? 0),
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'uri': uri.toString(),
    'title': title,
    'artist': artist,
    'album': album,
    'durationMs': duration.inMilliseconds,
  };

  final int id;
  final Uri uri;
  final String title;
  final String? artist;
  final String? album;
  final Duration duration;
}
