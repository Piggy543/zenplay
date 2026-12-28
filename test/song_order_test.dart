import 'package:flutter_test/flutter_test.dart';
import 'package:zenplay/library/song.dart';
import 'package:zenplay/library/song_order.dart';

void main() {
  var id = 0;
  Song song(String title, {String? artist, int addedAt = 0}) => Song(
    id: id++,
    uri: Uri(),
    title: title,
    artist: artist,
    addedAt: addedAt,
  );

  test('izvođač se uzima iz naziva samo kad nije zapisan', () {
    for (final (title, artist, expected) in [
      ('More', 'Mira Val', 'Mira Val'),
      ('Netko - More', 'Mira Val', 'Mira Val'),
      ('Mira Val - More', null, 'Mira Val'),
      ('Mira Val – More', ' ', 'Mira Val'),
      ('01 - Mira Val - More', null, 'Mira Val'),
      ('01 - More', null, null),
      ('Crno-bijelo', null, null),
      ('More', null, null),
    ]) {
      expect(artistOf(song(title, artist: artist)), expected, reason: title);
    }
    // Preimenovana pjesma izvođača i dalje ima u nazivu datoteke.
    expect(artistOf(song('Mira Val - More').named('More')), 'Mira Val');
  });

  test('pjesme se redaju iz bilo kojeg redoslijeda', () {
    final a = song('Čaj', artist: 'B', addedAt: 1);
    final b = song('Cesta', artist: 'C', addedAt: 3);
    final c = song('Zora', artist: 'A', addedAt: 2);
    expect(arrangeSongs([c, a, b], SongOrder.title), [b, a, c]);
    expect(arrangeSongs([b, a, c], SongOrder.artist), [c, a, b]);
    expect(arrangeSongs([a, b, c], SongOrder.newest), [b, c, a]);
  });
}
