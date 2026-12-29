// Provjera pravog sviranja na uređaju ili emulatoru. Traje oko pola minute.
// Skripta tool/emulator_test.sh usput gasi ekran.
import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:zenplay/audio/start_playback.dart';
import 'package:zenplay/audio/zen_audio_handler.dart';
import 'package:zenplay/library/song.dart';
import 'package:zenplay/timer/sleep_timer.dart';

const length = Duration(seconds: 3);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  late ZenAudioHandler playback;
  late List<Song> songs;
  late List<int> started;

  setUpAll(() async {
    playback = await startPlayback();
    songs = [for (var id = 0; id < 3; id++) await _tone(id)];
    playback.currentSong.addListener(
      () => started.add(playback.currentSong.value?.id ?? -1),
    );
  });
  setUp(() => started = []);

  Future<void> until(bool Function() condition, String what) async {
    final limit = DateTime.now().add(const Duration(seconds: 30));
    while (!condition()) {
      if (DateTime.now().isAfter(limit)) fail('Nije dočekano: $what');
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }

  /// Pjesma svira do kraja, a sljedeća se uopće ne učita.
  Future<void> stopsAfterCurrentSong(int index) async {
    playback.setStopAfterCurrent(true);
    await playback.playSongs(songs, index: index);
    final clock = Stopwatch()..start();
    await until(() => playback.isPlaying.value, 'početak');
    await until(() => !playback.isPlaying.value, 'kraj pjesme');
    debugPrint('Stalo nakon ${clock.elapsedMilliseconds} ms');
    expect(clock.elapsed, greaterThan(length * 0.9));
    await Future<void>.delayed(const Duration(seconds: 2));
    expect(playback.isPlaying.value, isFalse);
    expect(started, [index]);
    expect(playback.stopAfterCurrent.value, isFalse);
  }

  test('staje na kraju trenutne pjesme', () => stopsAfterCurrentSong(0));

  test('inače svira redom do zadnje i preskače obrisanu', () async {
    final missing = Song(
      id: 9,
      uri: Uri.file('/nema/je.wav'),
      title: 'Obrisana',
    );
    await playback.playSongs([songs[1], missing, songs[2]], index: 0);
    await until(() => started.contains(2), 'zadnja pjesma');
    expect(playback.isPlaying.value, isTrue);
    await until(() => !playback.isPlaying.value, 'kraj zadnje');
    expect(started, [1, 9, 2]);
  });

  test('trajna postavka staje nakon svake pjesme', () async {
    await playback.playSongs(songs, stopAfterEach: true);
    for (final id in [0, 1]) {
      await until(() => playback.isPlaying.value, 'početak');
      await until(() => !playback.isPlaying.value, 'kraj pjesme');
      expect(playback.currentSong.value, songs[id]);
      expect(playback.stopAfterCurrent.value, isTrue);
      await playback.skipToNext();
      await playback.play();
    }
    await playback.pause();
    // Druga playlista svira kao i dosad.
    await playback.playSongs([songs[2]]);
    expect(playback.stopAfterCurrent.value, isFalse);
    await playback.pause();
  });

  test('umjesto obrisane svira sljedeća, a prazan red stane', () async {
    await playback.playSongs(songs.sublist(0, 2));
    await until(() => playback.isPlaying.value, 'početak');
    await playback.removeSong(songs[0]);
    expect(playback.currentSong.value, songs[1]);
    expect(playback.isPlaying.value, isTrue);
    await playback.removeSong(songs[1]);
    await until(() => !playback.isPlaying.value, 'zaustavljanje');
    expect(started, [0, 1, -1]);
    // Nakon toga sviranje opet radi.
    await playback.playSongs([songs[2]]);
    await until(() => playback.isPlaying.value, 'novi početak');
    await playback.pause();
  });

  test('zvuk kreće i kad se odabere dvaput dok se player tek pali', () async {
    // Mjesto u pjesmi ide naprijed samo ako player zaista svira.
    Future<void> sounds() async {
      await until(() => playback.isPlaying.value, 'početak');
      await playback.position
          .firstWhere((at) => at > const Duration(milliseconds: 500))
          .timeout(const Duration(seconds: 10));
      await playback.pause();
    }

    for (final wait in [0, 5, 20, 50, 100, 200]) {
      await playback.stop();
      unawaited(playback.play());
      await Future<void>.delayed(Duration(milliseconds: wait));
      unawaited(playback.playSongs(songs, index: 1));
      await sounds();
      expect(playback.currentSong.value, songs[1], reason: '$wait ms');
    }
    await playback.stop();
    await playback.play();
    await sounds();
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('staje na kraju pjesme i s ugašenim ekranom', () async {
    // Obični ispis testa ne stiže u logcat, gdje ga čeka skripta.
    Zone.root.print('ZENPLAY_UGASI_EKRAN');
    await until(
      () => WidgetsBinding.instance.lifecycleState == AppLifecycleState.paused,
      'gašenje ekrana',
    );
    await stopsAfterCurrentSong(0);

    // Timer uz ponavljanje: glazba prelazi s pjesme na pjesmu do isteka.
    playback.setRepeat(true);
    await playback.playSongs(songs, index: 0);
    final clock = Stopwatch()..start();
    SleepTimer(playback).start(const Duration(seconds: 7));
    await until(() => playback.isPlaying.value, 'početak');
    await until(() => !playback.isPlaying.value, 'istek timera');
    debugPrint('Timer od 7000 ms stao nakon ${clock.elapsedMilliseconds} ms');
    expect(clock.elapsedMilliseconds, inInclusiveRange(6900, 8000));
    expect(started, [0, 1, 2]);
    playback.setRepeat(false);
    expect(WidgetsBinding.instance.lifecycleState, AppLifecycleState.paused);
  }, timeout: const Timeout(Duration(minutes: 2)));
}

/// Zvučna datoteka s jednim tonom, različitim za svaku pjesmu.
Future<Song> _tone(int id) async {
  const rate = 44100;
  final count = rate * length.inSeconds;
  final data = ByteData(44 + count * 2);
  void text(int offset, String value) {
    for (var i = 0; i < value.length; i++) {
      data.setUint8(offset + i, value.codeUnitAt(i));
    }
  }

  text(0, 'RIFF');
  data.setUint32(4, 36 + count * 2, Endian.little);
  text(8, 'WAVEfmt ');
  data
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little)
    ..setUint16(22, 1, Endian.little)
    ..setUint32(24, rate, Endian.little)
    ..setUint32(28, rate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  text(36, 'data');
  data.setUint32(40, count * 2, Endian.little);
  final frequency = 440 * (id + 1);
  for (var i = 0; i < count; i++) {
    final sample = 8000 * sin(2 * pi * frequency * i / rate);
    data.setInt16(44 + i * 2, sample.round(), Endian.little);
  }
  final file = File('${Directory.systemTemp.path}/ton_$id.wav');
  await file.writeAsBytes(data.buffer.asUint8List());
  return Song(id: id, uri: file.uri, title: 'Ton $id', duration: length);
}
