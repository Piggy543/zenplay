import 'package:flutter_test/flutter_test.dart';
import 'package:zenplay/library/song.dart';
import 'package:zenplay/library/song_search.dart';

void main() {
  Song song(int id, String title, [String? artist]) =>
      Song(id: id, uri: Uri(), title: title, artist: artist);

  final tea = song(1, 'Čaj u podne', 'Đorđe Žić');
  final walk = song(2, 'Lagana šetnja');
  final songs = [tea, walk];

  test('kvačice i velika slova nisu važni', () {
    for (final query in ['caj', 'ČAJ', 'dorde', 'zic', 'podne caj', ' čaj ']) {
      expect(searchSongs(songs, query), [tea], reason: query);
    }
    expect(searchSongs(songs, 'šetnja'), [walk]);
  });

  test('prazna pretraga prikazuje sve, a nepoznata ništa', () {
    expect(searchSongs(songs, '  '), songs);
    expect(searchSongs(songs, 'caj setnja'), isEmpty);
  });
}
