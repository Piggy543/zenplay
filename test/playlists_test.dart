import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenplay/library/song.dart';
import 'package:zenplay/playlists/playlist.dart';
import 'package:zenplay/playlists/playlists.dart';
import 'package:zenplay/providers.dart';

import 'fakes.dart';

void main() {
  test('playliste ostaju spremljene nakon ponovnog pokretanja', () async {
    final preferences = await emptyPreferences();
    ProviderContainer open() => ProviderContainer.test(
      overrides: [preferencesProvider.overrideWithValue(preferences)],
    );

    final playlists = open().read(playlistsProvider.notifier);
    final sleep = playlists.create('Za spavanje', songs: testSongs);
    final ride = playlists.create('Vožnja');
    playlists
      ..moveSong(sleep, 0, 2)
      ..removeSong(sleep, 0)
      ..addSong(ride, testSongs[1])
      ..addSong(ride, testSongs[1])
      ..rename(ride, 'Duga vožnja')
      ..delete(playlists.create('Višak'));

    final saved = open().read(playlistsProvider);
    expect(saved.map((list) => list.name), ['Za spavanje', 'Duga vožnja']);
    expect(saved[0].songs.map((song) => song.title), ['Treća', 'Prva']);
    expect(saved[1].songs.single.duration, testSongs[1].duration);
  });

  test('ponovno kopirana pjesma se prepozna, a obrisana ne', () {
    final saved = testSongs[0];
    final copied = Song(
      id: 77,
      uri: Uri.parse('content://media/77'),
      title: saved.title,
      duration: saved.duration,
    );
    expect(SongFinder(testSongs).findOnDevice(saved), testSongs[0]);
    expect(SongFinder([copied]).findOnDevice(saved), copied);
    expect(SongFinder([testSongs[1]]).findOnDevice(saved), isNull);
  });
}
