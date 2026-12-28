import 'package:flutter/foundation.dart';

import '../library/song.dart';
import 'saved_queue.dart';

/// Ono što ekrani i timer znaju o sviranju.
abstract interface class Playback {
  ValueListenable<Song?> get currentSong;

  /// Naziv playliste ili popisa koji svira.
  ValueListenable<String?> get playingFrom;
  ValueListenable<bool> get isPlaying;
  ValueListenable<bool> get stopAfterCurrent;

  /// Trajna postavka playliste koja svira: [stopAfterCurrent] se uključi uz
  /// svaku pjesmu. Za jednu pjesmu može se isključiti.
  ValueListenable<bool> get stopAfterEach;
  ValueListenable<bool> get shuffle;
  ValueListenable<bool> get repeat;
  Stream<Duration> get position;

  /// Pjesme nakon trenutne, redom kojim će svirati.
  ValueListenable<List<Song>> get upcoming;

  /// Javlja da je glazba stala zbog opcije "Stani nakon ove pjesme".
  Stream<void> get stoppedAfterCurrent;

  /// Trenutni red pjesama; `null` dok ništa nije odabrano.
  SavedQueue? get queueState;

  /// Priprema spremljeni red na zadnjem mjestu, ali ga ne pušta.
  Future<void> restore(SavedQueue queue, Duration at);

  /// Bez zadanog [index] prvu pjesmu bira način sviranja.
  Future<void> playSongs(
    List<Song> songs, {
    int? index,
    String? title,
    bool stopAfterEach = false,
  });

  /// Pjesma je preimenovana; sviranje se zbog toga ne prekida.
  void replaceSong(Song renamed);

  /// Datoteka je obrisana. Ako je baš ona svirala, nastavlja se sljedećom.
  Future<void> removeSong(Song song);

  /// Stavlja pjesmu iza trenutne, a ako ništa nije odabrano, odmah je pušta.
  Future<void> playNext(Song song);

  // Položaji su iz [upcoming].
  void moveUpcoming(int from, int to);
  void removeUpcoming(int index);
  Future<void> skipToUpcoming(int index);
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);

  /// Glasnoća samo ove aplikacije, od 0 do 1.
  Future<void> setVolume(double volume);
  Future<void> skipToNext();
  Future<void> skipToPrevious();
  void setStopAfterCurrent(bool value);
  void setStopAfterEach(bool value);

  // Nazivi `setShuffleMode` i `setRepeatMode` zauzeti su u audio_serviceu.
  void setShuffle(bool value);
  void setRepeat(bool value);
}
