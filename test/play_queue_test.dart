import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:zenplay/audio/play_queue.dart';
import 'package:zenplay/library/song.dart';

import 'fakes.dart';

void main() {
  /// Pjesme redom kako sviraju, najviše [limit].
  List<Song> playThrough(PlayQueue queue, {int limit = 100}) {
    final played = [queue.current!];
    while (played.length < limit) {
      final next = queue.completed();
      if (next == null) break;
      played.add(next);
    }
    return played;
  }

  // Svaki nasumični slučaj provjerava se s više različitih miješanja.
  Iterable<PlayQueue> queues({bool shuffle = false, bool repeat = false}) => [
    for (var seed = 0; seed < 50; seed++)
      PlayQueue(random: Random(seed))
        ..shuffle = shuffle
        ..repeat = repeat,
  ];

  test('redom, jednom', () {
    final queue = PlayQueue()..start(testSongs);
    expect(playThrough(queue), testSongs);
    expect(queue.finished, isTrue);
  });

  test('redom, ponavljaj', () {
    final queue = PlayQueue()
      ..repeat = true
      ..start(testSongs);
    expect(playThrough(queue, limit: 7), [
      ...testSongs,
      ...testSongs,
      testSongs[0],
    ]);
  });

  test('nasumično, jednom: svaka pjesma točno jednom', () {
    final orders = <String>{};
    for (final queue in queues(shuffle: true)) {
      queue.start(testSongs);
      final played = playThrough(queue);
      expect(played, unorderedEquals(testSongs));
      orders.add(played.map((song) => song.id).join());
    }
    expect(orders, hasLength(6), reason: 'svi redoslijedi su mogući');
  });

  test('nasumično, ponavljaj: svaki krug je potpun i nema dvije iste', () {
    for (final queue in queues(shuffle: true, repeat: true)) {
      queue.start(testSongs);
      final played = playThrough(queue, limit: 9);
      for (var round = 0; round < 9; round += 3) {
        expect(played.sublist(round, round + 3), unorderedEquals(testSongs));
      }
      for (var i = 1; i < played.length; i++) {
        expect(played[i], isNot(played[i - 1]));
      }
    }
  });

  test('nasumično kreće od odabrane pjesme', () {
    for (final queue in queues(shuffle: true)) {
      queue.start(testSongs, 1);
      expect(queue.current, testSongs[1]);
      expect(playThrough(queue), unorderedEquals(testSongs));
    }
  });

  test('"stani nakon ove pjesme" vrijedi jednom u svim načinima', () {
    for (final shuffle in [false, true]) {
      for (final repeat in [false, true]) {
        final queue = PlayQueue()
          ..shuffle = shuffle
          ..repeat = repeat
          ..start(testSongs, 0)
          ..stopAfterCurrent = true;
        expect(queue.completed(), isNull);
        expect(queue.current, testSongs[0]);
        expect(queue.stopAfterCurrent, isFalse);
        expect(queue.finished, isFalse, reason: 'nastavlja se istom pjesmom');
        expect(queue.completed(), isNotNull);
      }
    }
  });

  test('trajna postavka staje nakon svake pjesme, osim kad se isključi', () {
    final queue = PlayQueue()
      ..start(testSongs)
      ..stopAfterEach = true
      ..stopAfterCurrent = true;
    expect(queue.completed(), isNull);
    expect(queue.stopAfterCurrent, isTrue);
    expect(queue.next(), testSongs[1]);
    expect(queue.completed(), isNull);
    // Jednom dalje bez zaustavljanja, a zatim opet po postavci.
    queue.stopAfterCurrent = false;
    expect(queue.completed(), testSongs[2]);
    expect(queue.completed(), isNull);
    expect(queue.current, testSongs[2]);
  });

  test('ručni prelazak ne troši "stani nakon ove pjesme"', () {
    final queue = PlayQueue()
      ..start(testSongs)
      ..stopAfterCurrent = true;
    expect(queue.next(), testSongs[1]);
    expect(queue.completed(), isNull);
    expect(queue.current, testSongs[1]);
  });

  test('promjena načina ne prekida trenutnu pjesmu', () {
    final queue = PlayQueue()..start(testSongs, 1);
    queue.shuffle = true;
    expect(queue.current, testSongs[1]);
    queue.shuffle = false;
    expect(queue.current, testSongs[1]);
    expect(queue.next(), testSongs[2]);
  });

  test('nakon kraja kreće ispočetka, osim ako je pjesma premotana', () {
    final queue = PlayQueue()..start(testSongs, 2);
    expect(queue.completed(), isNull);
    expect(queue.finished, isTrue);
    queue.resumeCurrent();
    expect(queue.finished, isFalse);
    expect(queue.restart(), testSongs[0]);
  });

  test('jedna pjesma se može ponavljati', () {
    final queue = PlayQueue()
      ..shuffle = true
      ..repeat = true
      ..start([testSongs[0]]);
    expect(queue.completed(), testSongs[0]);
  });

  test('prije prve pjesme nema prethodne', () {
    final queue = PlayQueue()..start(testSongs);
    expect(queue.previous(), isNull);
    queue.next();
    expect(queue.previous(), testSongs[0]);
  });

  test('prazan red ne svira ništa', () {
    final queue = PlayQueue()..repeat = true;
    expect(queue.current, isNull);
    expect(queue.next(), isNull);
    expect(queue.previous(), isNull);
    expect(queue.completed(), isNull);
  });

  test('preimenovanje ne mijenja mjesto u redu', () {
    final queue = PlayQueue()
      ..start(testSongs, 1)
      ..replace(testSongs[1].named('Nova'));
    expect(queue.current!.title, 'Nova');
    expect(queue.next(), testSongs[2]);
  });

  test('obrisanu pjesmu zamjenjuje sljedeća', () {
    final queue = PlayQueue()..start(testSongs, 1);
    expect(queue.remove(0), isTrue);
    expect(queue.current, testSongs[1]);
    expect(queue.remove(1), isTrue);
    expect(queue.current, testSongs[2]);
    // Zadnja nema sljedeću, a prazan red ne svira.
    expect(queue.remove(2), isFalse);
    expect(queue.current, isNull);
    expect(queue.save(), isNull);

    queue.start(testSongs, 2);
    expect(queue.remove(2), isFalse);
    expect(queue.current, testSongs[1]);
    queue
      ..repeat = true
      ..start(testSongs, 2);
    expect(queue.remove(2), isTrue);
    expect(queue.current, testSongs[0]);
  });

  test('brisanje uz nasumično sviranje ne gubi ostale pjesme', () {
    for (final queue in queues(shuffle: true, repeat: true)) {
      queue
        ..start(testSongs)
        ..next()
        ..remove(1);
      expect(queue.length, 2);
      expect(playThrough(queue, limit: 4).toSet(), {
        testSongs[0],
        testSongs[2],
      });
    }
  });

  group('što slijedi', () {
    List<int> ids(PlayQueue queue) => [
      for (final song in queue.upcoming) song.id,
    ];
    final extra = Song(id: 9, uri: Uri(), title: 'Nova');

    test('sviraj sljedeće dodaje ili premješta pjesmu', () {
      final queue = PlayQueue()
        ..start(testSongs, 1)
        ..playNext(extra);
      expect(ids(queue), [9, 2]);
      // Već odsvirana pjesma dolazi na red ponovno, a trenutna ostaje.
      queue.playNext(testSongs[0]);
      expect(ids(queue), [0, 9, 2]);
      queue.playNext(testSongs[1]);
      expect(queue.current, testSongs[1]);
      expect(ids(queue), [0, 9, 2]);
    });

    test(
      'nasumično: promjene ne gube pjesme i vrijede i nakon isključenja',
      () {
        for (final queue in queues(shuffle: true)) {
          queue
            ..start(testSongs)
            ..next()
            ..playNext(extra);
          final current = queue.current;
          expect(ids(queue).first, 9);
          expect(queue.length, 4);
          queue.moveUpcoming(0, 1);
          expect(ids(queue).last, 9);
          queue.playNext(extra);
          queue.shuffle = false;
          expect(queue.current, current);
          expect(ids(queue).first, 9);
        }
      },
    );

    test('premještanje, micanje i skok', () {
      final queue = PlayQueue()
        ..start([...testSongs, extra], 0)
        ..moveUpcoming(2, 0);
      expect(ids(queue), [9, 1, 2]);
      queue.removeUpcoming(1);
      expect(ids(queue), [9, 2]);
      expect(queue.skipToUpcoming(1).id, 2);
      expect(ids(queue), isEmpty);
      expect(queue.previous()!.id, 9);
    });
  });
}
