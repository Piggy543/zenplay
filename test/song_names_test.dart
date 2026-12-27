import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenplay/library/song.dart';
import 'package:zenplay/library/song_names.dart';
import 'package:zenplay/playlists/playlist.dart';
import 'package:zenplay/playlists/playlists.dart';
import 'package:zenplay/providers.dart';

import 'fakes.dart';

/// Pjesma bez zapisanog naslova: Android za naslov uzima naziv datoteke.
class _UntaggedLibrary extends FakeSongLibrary {
  @override
  Future<bool> rename(Song song, String name) async {
    found = [
      for (final old in found)
        old.id == song.id
            ? Song(
                id: old.id,
                uri: old.uri,
                title: name,
                duration: old.duration,
              )
            : old,
    ];
    return true;
  }
}

void main() {
  for (final library in [FakeSongLibrary(), _UntaggedLibrary()]) {
    test(
      'novi naziv ostaje i na playlistama (${library.runtimeType})',
      () async {
        final preferences = await emptyPreferences();
        ProviderContainer open() => ProviderContainer.test(
          overrides: [
            preferencesProvider.overrideWithValue(preferences),
            songLibraryProvider.overrideWithValue(library),
            playbackProvider.overrideWithValue(FakePlayback()),
          ],
        );
        final first = open();
        first
            .read(playlistsProvider.notifier)
            .create('Vožnja', songs: testSongs);
        final names = first.read(songNamesProvider.notifier);
        await names.rename(testSongs[0], 'Šetnja');
        // Drugo preimenovanje zamjenjuje prvo.
        final shown = await first.read(songsProvider.future);
        await names.rename(shown.firstWhere((s) => s.id == 0), 'Čaj u podne');

        final reopened = open();
        final songs = await reopened.read(songsProvider.future);
        expect(songs.firstWhere((s) => s.id == 0).title, 'Čaj u podne');
        final finder = SongFinder(songs);
        expect(
          reopened
              .read(playlistsProvider)
              .single
              .songs
              .map((saved) => finder.findOnDevice(saved)?.title),
          ['Čaj u podne', 'Druga', 'Treća'],
        );

        // Ponovno kopirana datoteka dobije novi broj, a ostaje ista pjesma.
        final old = library.found.firstWhere((s) => s.id == 0);
        final copied = applyNames([
          Song(id: 50, uri: old.uri, title: old.title, duration: old.duration),
        ], reopened.read(songNamesProvider));
        expect(copied.single.title, 'Čaj u podne');
        expect(
          SongFinder(copied)
              .findOnDevice(reopened.read(playlistsProvider).single.songs[0]),
          copied.single,
        );
      },
    );
  }

  test('brisanje miče pjesmu svugdje, ali kopija ostaje', () async {
    final copy = Song(
      id: 9,
      uri: Uri.parse('content://media/9'),
      title: testSongs[1].title,
      duration: testSongs[1].duration,
    );
    final library = FakeSongLibrary()..found = [...testSongs, copy];
    final playback = FakePlayback();
    final container = ProviderContainer.test(
      overrides: [
        preferencesProvider.overrideWithValue(await emptyPreferences()),
        songLibraryProvider.overrideWithValue(library),
        playbackProvider.overrideWithValue(playback),
      ],
    );
    container
        .read(playlistsProvider.notifier)
        .create('Vožnja', songs: testSongs);
    await playback.playSongs(testSongs);
    final names = container.read(songNamesProvider.notifier);
    List<int> saved() => [
      for (final song in container.read(playlistsProvider).single.songs)
        song.id,
    ];

    library.allowDelete = false;
    expect(await names.delete(testSongs[0]), isFalse);
    expect(saved(), [0, 1, 2]);

    library.allowDelete = true;
    expect(await names.delete(testSongs[0]), isTrue);
    expect(saved(), [1, 2]);
    expect(playback.queue, testSongs.sublist(1));
    expect(await container.read(songsProvider.future), hasLength(3));

    expect(await names.delete(testSongs[1]), isTrue);
    expect(saved(), [1, 2]);
    final songs = await container.read(songsProvider.future);
    expect(SongFinder(songs).findOnDevice(testSongs[1]), copy);
  });

  test('preimenovana pjesma dolazi na svoje mjesto po abecedi', () async {
    Song song(int id, String title) => Song(
      id: id,
      uri: Uri(),
      title: title,
      duration: Duration(minutes: id),
    );
    final songs = [song(1, 'Cvijet'), song(2, 'Dan'), song(3, 'Track 01')];
    final names = {'["Track 01",null,180000]': 'Čaj'};
    expect(applyNames(songs, names).map((s) => s.title), [
      'Cvijet',
      'Čaj',
      'Dan',
    ]);
  });
}
