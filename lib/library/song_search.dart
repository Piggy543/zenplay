import 'song.dart';

const _plain = {
  'č': 'c', 'ć': 'c', 'ž': 'z', 'š': 's', 'đ': 'd', //
  'á': 'a', 'à': 'a', 'â': 'a', 'ä': 'a', 'ã': 'a', 'å': 'a',
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
  'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
  'ó': 'o', 'ò': 'o', 'ô': 'o', 'ö': 'o', 'õ': 'o',
  'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
  'ñ': 'n', 'ç': 'c',
};

String _fold(String text) =>
    text.toLowerCase().split('').map((char) => _plain[char] ?? char).join();

/// Pjesme kojima naslov ili izvođač sadrže svaku upisanu riječ.
///
/// Velika slova i kvačice nisu važni: "caj" pronalazi "Čaj u podne".
List<Song> searchSongs(List<Song> songs, String query) {
  final words = _fold(query).split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  if (words.isEmpty) return songs;
  return [
    for (final song in songs)
      if (_fold('${song.title} ${song.artist ?? ''}') case final text
          when words.every(text.contains))
        song,
  ];
}
