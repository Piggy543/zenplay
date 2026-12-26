import 'package:flutter_test/flutter_test.dart';
import 'package:zenplay/audio/play_queue.dart';

import 'fakes.dart';

void main() {
  late PlayQueue queue;
  setUp(() => queue = PlayQueue()..start(testSongs, 0));

  test('nakon pjesme dolazi sljedeća, a nakon zadnje glazba staje', () {
    expect(queue.completed(), testSongs[1]);
    expect(queue.completed(), testSongs[2]);
    expect(queue.completed(), isNull);
    expect(queue.current, testSongs[2]);
  });

  test('"stani nakon ove pjesme" vrijedi jednom i ne mijenja pjesmu', () {
    queue.stopAfterCurrent = true;
    expect(queue.completed(), isNull);
    expect(queue.current, testSongs[0]);
    expect(queue.stopAfterCurrent, isFalse);
    expect(queue.completed(), testSongs[1]);
  });

  test('ručni prelazak ne troši "stani nakon ove pjesme"', () {
    queue.stopAfterCurrent = true;
    expect(queue.next(), testSongs[1]);
    expect(queue.completed(), isNull);
    expect(queue.current, testSongs[1]);
  });

  test('prije prve pjesme nema prethodne', () {
    expect(queue.previous(), isNull);
    queue.next();
    expect(queue.previous(), testSongs[0]);
  });

  test('prazan red ne svira ništa', () {
    final empty = PlayQueue();
    expect(empty.current, isNull);
    expect(empty.next(), isNull);
    expect(empty.previous(), isNull);
    expect(empty.completed(), isNull);
  });
}
