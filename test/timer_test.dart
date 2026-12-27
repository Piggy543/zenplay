import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenplay/timer/minutes.dart';
import 'package:zenplay/timer/sleep_timer.dart';

import 'fakes.dart';

void main() {
  test('minute se čitaju sa zarezom i točkom', () {
    const threeAndHalf = Duration(minutes: 3, seconds: 30);
    expect(parseMinutes('3,5'), threeAndHalf);
    expect(parseMinutes(' 3.5 '), threeAndHalf);
    expect(parseMinutes('3,50'), threeAndHalf);
    expect(parseMinutes('12'), const Duration(minutes: 12));
    expect(parseMinutes('0,25'), const Duration(seconds: 15));
    expect(parseMinutes('1440'), const Duration(hours: 24));
  });

  test('neispravan unos se odbija', () {
    for (final text in ['', '0', '0,001', ',', '-3', '3,5,1', 'tri', '1441']) {
      expect(parseMinutes(text), isNull, reason: text);
    }
  });

  group('timer', () {
    late FakePlayback playback;

    void run(void Function(FakeAsync async, SleepTimer timer) body) {
      fakeAsync((async) {
        playback = FakePlayback()..isPlaying.value = true;
        final start = DateTime(2026);
        body(async, SleepTimer(playback, now: () => start.add(async.elapsed)));
      });
    }

    test('3,5 minute staje točno na vrijeme', () {
      run((async, timer) {
        timer.start(parseMinutes('3,5')!);
        async.elapse(const Duration(minutes: 3, seconds: 29));
        expect(playback.isPlaying.value, isTrue);
        async.elapse(const Duration(seconds: 1));
        expect(playback.isPlaying.value, isFalse);
        expect(timer.deadline.value, isNull);
      });
    });

    test('uz "stani nakon ove pjesme" pjesma svira do kraja', () {
      run((async, timer) {
        playback.stopAfterCurrent.value = true;
        timer.start(const Duration(minutes: 1));
        async.elapse(const Duration(minutes: 2));
        expect(playback.isPlaying.value, isTrue);
        expect(timer.deadline.value, isNull);
      });
    });

    test('uz stišavanje glazba utihne zadnjih 10 sekundi', () {
      run((async, timer) {
        timer.fadeOut.value = true;
        timer.start(const Duration(minutes: 1));
        async.elapse(const Duration(seconds: 50));
        expect(playback.volume, 1);
        async.elapse(const Duration(seconds: 5));
        expect(playback.volume, closeTo(0.5, 0.03));
        // Produženje odmah vraća punu glasnoću.
        timer.extend(const Duration(minutes: 5));
        expect(playback.volume, 1);
        async.elapse(const Duration(minutes: 5, seconds: 4));
        expect(playback.volume, lessThan(0.15));
        expect(playback.isPlaying.value, isTrue);
        async.elapse(const Duration(seconds: 1));
        expect(playback.isPlaying.value, isFalse);
        expect(playback.volume, 1);
      });
    });

    test('bez opcije ili uz "stani nakon ove pjesme" nema stišavanja', () {
      run((async, timer) {
        timer.start(const Duration(seconds: 20));
        async.elapse(const Duration(seconds: 15));
        expect(playback.volume, 1);
        playback.stopAfterCurrent.value = true;
        timer.fadeOut.value = true;
        async.elapse(const Duration(seconds: 3));
        expect(playback.volume, 1);
      });
    });

    test('poništi se kad glazba stane na kraju pjesme', () {
      run((async, timer) {
        timer.start(const Duration(minutes: 5));
        playback.stopped.add(null);
        async.flushMicrotasks();
        expect(timer.deadline.value, isNull);
      });
    });

    test('odbrojava i na pauzi, a istekli ne prekida novo sviranje', () {
      run((async, timer) {
        timer.start(const Duration(minutes: 1));
        playback.isPlaying.value = false;
        // Mobitel spava: vrijeme prolazi, a odgođeni posao se ne izvodi.
        async.elapseBlocking(const Duration(minutes: 2));
        playback.isPlaying.value = true;
        async.flushTimers();
        expect(playback.isPlaying.value, isTrue);
      });
    });

    test('napredak ide od početka do isteka, a produženje ga smanji', () {
      run((async, timer) {
        expect(timer.progress, 0);
        timer.start(const Duration(minutes: 10));
        expect(timer.progress, 0);
        async.elapse(const Duration(minutes: 5));
        expect(timer.progress, 0.5);
        timer.extend(const Duration(minutes: 10));
        expect(timer.progress, 0.25);
        async.elapse(const Duration(minutes: 15));
        expect(timer.progress, 0);
      });
    });

    test('može se produžiti, zamijeniti i poništiti', () {
      run((async, timer) {
        timer.start(const Duration(minutes: 1));
        timer.extend(const Duration(minutes: 5));
        expect(timer.remaining, const Duration(minutes: 6));
        timer.start(const Duration(minutes: 2));
        expect(timer.remaining, const Duration(minutes: 2));
        timer.cancel();
        async.elapse(const Duration(hours: 1));
        expect(playback.isPlaying.value, isTrue);
      });
    });
  });
}
