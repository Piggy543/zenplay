import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:zenplay/audio/playback.dart';
import 'package:zenplay/audio/saved_queue.dart';
import 'package:zenplay/library/song.dart';
import 'package:zenplay/library/song_library.dart';
import 'package:zenplay/quiet/quiet_mode.dart';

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

  Uint8List? art;

  @override
  Future<Uint8List?> artwork(int songId, {required int size}) async => art;

  bool allowRename = true;

  @override
  Future<bool> rename(Song song, String name) async {
    if (found.any((other) => other.title == name)) {
      throw PlatformException(code: 'exists');
    }
    return allowRename;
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
  final ValueNotifier<String?> playingFrom = ValueNotifier(null);
  @override
  final ValueNotifier<bool> shuffle = ValueNotifier(false);
  @override
  final ValueNotifier<bool> repeat = ValueNotifier(false);
  final stopped = StreamController<void>.broadcast();
  @override
  Stream<void> get stoppedAfterCurrent => stopped.stream;
  List<Song> queue = [];
  @override
  Stream<Duration> get position => Stream.value(const Duration(seconds: 65));

  @override
  Future<void> playSongs(List<Song> songs, {int? index, String? title}) async {
    queue = songs;
    playingFrom.value = title;
    currentSong.value = songs[index ?? 0];
    isPlaying.value = true;
  }

  double volume = 1;

  @override
  Future<void> setVolume(double value) async => volume = value;

  @override
  SavedQueue? queueState;
  Duration? restoredAt;

  @override
  Future<void> restore(SavedQueue saved, Duration at) async {
    queueState = saved;
    restoredAt = at;
  }

  @override
  void replaceSong(Song renamed) {
    if (currentSong.value?.id == renamed.id) currentSong.value = renamed;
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
  void setShuffle(bool value) => shuffle.value = value;

  @override
  void setRepeat(bool value) => repeat.value = value;

  @override
  void setStopAfterCurrent(bool value) => stopAfterCurrent.value = value;
}

class FakeQuietMode implements QuietMode {
  bool supported = true;
  bool access = true;
  int settingsOpened = 0;
  final List<bool> calls = [];

  @override
  Future<bool> isSupported() async => supported;

  @override
  Future<bool> hasAccess() async => access;

  @override
  Future<void> openAccessSettings() async => settingsOpened++;

  @override
  Future<void> setActive(bool active) async => calls.add(active);
}

Future<SharedPreferencesWithCache> emptyPreferences() {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  return SharedPreferencesWithCache.create(
    cacheOptions: const SharedPreferencesWithCacheOptions(),
  );
}
