import 'package:flutter/foundation.dart';

import '../library/song.dart';

/// Ono što ekrani i timer znaju o sviranju.
abstract interface class Playback {
  ValueListenable<Song?> get currentSong;

  /// Naziv playliste ili popisa koji svira.
  ValueListenable<String?> get playingFrom;
  ValueListenable<bool> get isPlaying;
  ValueListenable<bool> get stopAfterCurrent;
  ValueListenable<bool> get shuffle;
  ValueListenable<bool> get repeat;
  Stream<Duration> get position;

  /// Javlja da je glazba stala zbog opcije "Stani nakon ove pjesme".
  Stream<void> get stoppedAfterCurrent;

  /// Bez zadanog [index] prvu pjesmu bira način sviranja.
  Future<void> playSongs(List<Song> songs, {int? index, String? title});

  /// Pjesma je preimenovana; sviranje se zbog toga ne prekida.
  void replaceSong(Song renamed);
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);
  Future<void> skipToNext();
  Future<void> skipToPrevious();
  void setStopAfterCurrent(bool value);

  // Nazivi `setShuffleMode` i `setRepeatMode` zauzeti su u audio_serviceu.
  void setShuffle(bool value);
  void setRepeat(bool value);
}
