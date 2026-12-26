// Provjera pravog sviranja na uređaju ili emulatoru. Traje oko pola minute.
// Skripta tool/emulator_test.sh usput gasi ekran.
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:zenplay/audio/start_playback.dart';
import 'package:zenplay/audio/zen_audio_handler.dart';
import 'package:zenplay/library/song.dart';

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
      () => started.add(playback.currentSong.value!.id),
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
    await playback.playSongs(songs, index);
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
    await playback.playSongs([songs[1], missing, songs[2]], 0);
    await until(() => started.contains(2), 'zadnja pjesma');
    expect(playback.isPlaying.value, isTrue);
    await until(() => !playback.isPlaying.value, 'kraj zadnje');
    expect(started, [1, 9, 2]);
  });

  test('staje na kraju pjesme i s ugašenim ekranom', () async {
    debugPrint('ZENPLAY_UGASI_EKRAN');
    await until(
      () => WidgetsBinding.instance.lifecycleState == AppLifecycleState.paused,
      'gašenje ekrana',
    );
    await stopsAfterCurrentSong(0);
    expect(WidgetsBinding.instance.lifecycleState, AppLifecycleState.paused);
  });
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
