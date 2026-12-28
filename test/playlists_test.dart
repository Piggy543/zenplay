import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenplay/backup/backup.dart';
import 'package:zenplay/library/song.dart';
import 'package:zenplay/library/song_order.dart';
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

  test('omiljene su prva playlista i pjesma se u njih doda jednom', () async {
    final preferences = await emptyPreferences();
    final container = ProviderContainer.test(
      overrides: [preferencesProvider.overrideWithValue(preferences)],
    );
    final playlists = container.read(playlistsProvider.notifier)
      ..create('Vožnja')
      ..toggleFavorite(testSongs[1])
      ..toggleFavorite(testSongs[0]);
    final favorites = container.read(playlistsProvider).first;
    expect(favorites.isFavorites, isTrue);
    expect(favorites.songs, [testSongs[1], testSongs[0]]);
    playlists.toggleFavorite(testSongs[1]);
    expect(playlists.isFavorite(testSongs[1]), isFalse);
    expect(playlists.isFavorite(testSongs[0]), isTrue);
    expect(playlists.create('Nova'), 2);
  });

  test('kopija se na drugom mobitelu veže uz prave pjesme', () async {
    final old = ProviderContainer.test(
      overrides: [
        preferencesProvider.overrideWithValue(await emptyPreferences()),
      ],
    );
    old.read(playlistsProvider.notifier)
      ..create('Vožnja', songs: [testSongs[0].named('Čaj'), testSongs[2]])
      ..toggleFavorite(testSongs[1])
      ..setStopAfterEach(1, true);
    final text = Backup(
      playlists: old.read(playlistsProvider),
      songNames: const {},
    ).encode();

    final fresh = ProviderContainer.test(
      overrides: [
        preferencesProvider.overrideWithValue(await emptyPreferences()),
      ],
    );
    // Iste pjesme s obrnutim brojevima, a Treća nije kopirana.
    Song moved(int id, Song song) => Song(
      id: id,
      uri: Uri.parse('content://novi/$id'),
      title: song.title,
      duration: song.duration,
    );
    final onDevice = [moved(1, testSongs[0]), moved(0, testSongs[1])];
    final playlists = fresh.read(playlistsProvider.notifier)
      ..create('Moja')
      ..create('Vožnja', songs: [onDevice[1]])
      ..restore(Backup.decode(text).playlists, onDevice);

    final lists = fresh.read(playlistsProvider);
    expect(lists.map((list) => list.name), ['', 'Moja', 'Vožnja']);
    expect(lists.map((list) => list.stopAfterEach), [false, false, true]);
    expect(lists.first.songs.single.uri, onDevice[1].uri);
    final ride = lists.last.songs;
    expect(ride.map((song) => song.title), ['Čaj', 'Treća']);
    expect(ride.first.uri, onDevice[0].uri);
    expect(SongFinder(onDevice).findOnDevice(ride.last), isNull);
    // Kad se pjesma kasnije kopira, playlista je pronađe.
    final late = moved(7, testSongs[2]);
    expect(SongFinder([...onDevice, late]).findOnDevice(ride.last), late);
    expect(playlists.isFavorite(onDevice[1]), isTrue);
  });

  test('tuđa ili oštećena datoteka se odbija', () {
    for (final text in [
      '',
      '[]',
      '{"app":"nešto"}',
      '{"app":"zenplay"}',
      '{"app":"zenplay","playlists":[{"id":"x"}],"songNames":{}}',
    ]) {
      expect(() => Backup.decode(text), throwsFormatException, reason: text);
    }
  });

  test('redoslijed po izvođaču i datumu čuva redoslijed po nazivu', () {
    Song song(int id, String title, String? artist, int addedAt) => Song(
      id: id,
      uri: Uri(),
      title: title,
      artist: artist,
      addedAt: addedAt,
    );
    final songs = [
      song(1, 'A', null, 5),
      song(2, 'B', 'Šime', 9),
      song(3, 'C', 'Sara', 5),
      song(4, 'D', 'Šime', 7),
      song(5, 'E', 'Tin', 9),
    ];
    List<int> ids(SongOrder order) => [
      for (final song in sortSongs(songs, order)) song.id,
    ];
    expect(ids(SongOrder.title), [1, 2, 3, 4, 5]);
    expect(ids(SongOrder.artist), [3, 2, 4, 5, 1]);
    expect(ids(SongOrder.newest), [2, 5, 4, 1, 3]);
  });
}
