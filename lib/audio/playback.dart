import 'package:flutter/foundation.dart';

import '../library/song.dart';

/// Ono što ekrani znaju o sviranju.
abstract interface class Playback {
  ValueListenable<Song?> get currentSong;
  ValueListenable<bool> get isPlaying;
  ValueListenable<bool> get stopAfterCurrent;
  Stream<Duration> get position;

  Future<void> playSongs(List<Song> songs, int index);
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);
  Future<void> skipToNext();
  Future<void> skipToPrevious();
  void setStopAfterCurrent(bool value);
}
