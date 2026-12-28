import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:zenplay/audio/play_queue.dart';
import 'package:zenplay/audio/remember_session.dart';

import 'fakes.dart';

class _Playback extends FakePlayback {
  final places = StreamController<Duration>.broadcast(sync: true);

  @override
  Stream<Duration> get position => places.stream;
}

void main() {
  test('nakon ponovnog pokretanja vraća pjesmu, mjesto i playlistu', () async {
    final preferences = await emptyPreferences();
    final first = _Playback();
    rememberSession(first, preferences);
    expect(first.restoredAt, isNull);

    final songs = [testSongs[0], testSongs[1].named('Čaj'), testSongs[2]];
    final queue = PlayQueue()
      ..shuffle = true
      ..start(songs, 1);
    first
      ..queueState = queue.save(title: 'Vožnja')
      ..currentSong.value = songs[1];
    for (var second = 1; second <= 42; second++) {
      first.places.add(Duration(seconds: second));
    }
    first.isPlaying.value = true;
    first.isPlaying.value = false;

    final second = _Playback();
    rememberSession(second, preferences);
    expect(second.restoredAt, const Duration(seconds: 42));
    expect(second.queueState!.title, 'Vožnja');
    final restored = PlayQueue()..restore(second.queueState!);
    expect(restored.current!.title, 'Čaj');
    expect(restored.next()!.id, queue.next()!.id);

    // Nova pjesma kreće od početka.
    first
      ..queueState = queue.save(title: 'Vožnja')
      ..currentSong.value = queue.current;
    final third = _Playback();
    rememberSession(third, preferences);
    expect(third.restoredAt, Duration.zero);
    expect(third.queueState!.position, 1);
  });

  test(
    'pamti trajno zaustavljanje i kad se promijeni usred sviranja',
    () async {
      final preferences = await emptyPreferences();
      final queue = PlayQueue()..start(testSongs);
      final first = _Playback();
      rememberSession(first, preferences);
      first
        ..queueState = queue.save(title: 'Meditacije')
        ..currentSong.value = testSongs[0];
      queue.stopAfterEach = true;
      first
        ..queueState = queue.save(title: 'Meditacije')
        ..setStopAfterEach(true);

      final second = _Playback();
      rememberSession(second, preferences);
      expect(second.queueState!.stopAfterEach, isTrue);
    },
  );

  test('kad se obriše zadnja pjesma u redu, nema se što vratiti', () async {
    final preferences = await emptyPreferences();
    final playback = _Playback();
    rememberSession(playback, preferences);
    playback
      ..queueState = (PlayQueue()..start([testSongs[0]])).save()
      ..currentSong.value = testSongs[0]
      ..queueState = null
      ..currentSong.value = null;

    final reopened = _Playback();
    rememberSession(reopened, preferences);
    expect(reopened.restoredAt, isNull);
  });

  test('neispravan zapis ne ruši pokretanje', () async {
    final preferences = await emptyPreferences();
    await preferences.setString('sessionQueue', '{"songs":');
    await preferences.setString('sessionPlace', '{}');
    final playback = _Playback();
    rememberSession(playback, preferences);
    expect(playback.restoredAt, isNull);
  });
}
