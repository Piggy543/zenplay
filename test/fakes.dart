import 'package:flutter/foundation.dart';
import 'package:zenplay/audio/playback.dart';
import 'package:zenplay/library/song.dart';
import 'package:zenplay/library/song_library.dart';

final testSongs = [
  for (final (index, title) in ['Prva', 'Druga', 'Treća'].indexed)
    Song(
      id: index,
      uri: Uri.parse('content://media/$index'),
      title: title,
      duration: const Duration(minutes: 3, seconds: 5),
    ),
];

class FakeSongLibrary implements SongLibrary {
  bool granted = true;
  MusicPermission answer = MusicPermission.granted;
  List<Song> found = testSongs;
  Object? error;
  int settingsOpened = 0;

  @override
  Future<bool> hasPermission() async => granted;

  @override
  Future<MusicPermission> requestPermission() async => answer;

  @override
  Future<void> openSettings() async => settingsOpened++;

  @override
  Future<List<Song>> songs() async {
    if (error case final error?) throw error;
    return found;
  }
}

class FakePlayback implements Playback {
  @override
  final ValueNotifier<Song?> currentSong = ValueNotifier(null);
  @override
  final ValueNotifier<bool> isPlaying = ValueNotifier(false);
  @override
  final ValueNotifier<bool> stopAfterCurrent = ValueNotifier(false);
  @override
  Stream<Duration> get position => Stream.value(const Duration(seconds: 65));

  @override
  Future<void> playSongs(List<Song> songs, int index) async {
    currentSong.value = songs[index];
    isPlaying.value = true;
  }

  @override
  Future<void> play() async => isPlaying.value = true;

  @override
  Future<void> pause() async => isPlaying.value = false;

  @override
  Future<void> seek(Duration position) async {}

  @override
  Future<void> skipToNext() async {}

  @override
  Future<void> skipToPrevious() async {}

  @override
  void setStopAfterCurrent(bool value) => stopAfterCurrent.value = value;
}
