class Song {
  const Song({
    required this.id,
    required this.uri,
    required this.title,
    String? fileTitle,
    this.artist,
    this.album,
    this.duration = Duration.zero,
    this.addedAt = 0,
  }) : fileTitle = fileTitle ?? title;

  factory Song.fromMap(Map<Object?, Object?> map) => Song(
    id: map['id']! as int,
    uri: Uri.parse(map['uri']! as String),
    title: (map['name'] ?? map['title']) as String? ?? '',
    fileTitle: map['title'] as String? ?? '',
    artist: map['artist'] as String?,
    album: map['album'] as String?,
    duration: Duration(milliseconds: map['durationMs'] as int? ?? 0),
    addedAt: map['addedAt'] as int? ?? 0,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'uri': uri.toString(),
    'title': fileTitle,
    if (title != fileTitle) 'name': title,
    'artist': artist,
    'album': album,
    'durationMs': duration.inMilliseconds,
  };

  Song named(String name) => Song(
    id: id,
    uri: uri,
    title: name,
    fileTitle: fileTitle,
    artist: artist,
    album: album,
    duration: duration,
    addedAt: addedAt,
  );

  final int id;
  final Uri uri;

  /// Naziv koji se prikazuje: zadao ga je korisnik ili je jednak [fileTitle].
  final String title;

  /// Naslov koji Android čita iz datoteke.
  final String fileTitle;
  final String? artist;
  final String? album;
  final Duration duration;

  /// Kad je datoteka stigla na mobitel, u sekundama od 1970.
  final int addedAt;
}

final _separator = RegExp(r'\s+[-–—]\s+');
final _letter = RegExp(r'\p{L}', unicode: true);

/// Izvođač zapisan u pjesmi. Kad ga nema, uzima se iz naziva oblika
/// "Izvođač - Naziv", uz preskakanje rednog broja ispred.
String? artistOf(Song song) {
  final saved = song.artist?.trim() ?? '';
  if (saved.isNotEmpty) return saved;
  for (final title in {song.title, song.fileTitle}) {
    final parts = title
        .trim()
        .split(_separator)
        .skipWhile((part) => !_letter.hasMatch(part))
        .toList();
    if (parts.length > 1) return parts.first;
  }
  return null;
}
