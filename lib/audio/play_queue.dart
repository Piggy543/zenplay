import '../library/song.dart';

/// Odlučuje što svira sljedeće. Ne zna ništa o zvuku, pa se lako testira.
class PlayQueue {
  List<Song> _songs = const [];
  int _index = 0;

  /// Glazba staje na kraju trenutne pjesme. Isključi se čim se potroši.
  bool stopAfterCurrent = false;

  Song? get current => _songs.isEmpty ? null : _songs[_index];

  void start(List<Song> songs, int index) {
    RangeError.checkValidIndex(index, songs);
    _songs = List.unmodifiable(songs);
    _index = index;
  }

  /// Prelazi na sljedeću pjesmu; `null` ako je trenutna zadnja.
  Song? next() {
    if (_index + 1 >= _songs.length) return null;
    _index++;
    return current;
  }

  Song? previous() {
    if (_songs.isEmpty || _index == 0) return null;
    _index--;
    return current;
  }

  /// Trenutna pjesma je odsvirana do kraja. `null` znači da glazba staje.
  Song? completed() {
    if (stopAfterCurrent) {
      stopAfterCurrent = false;
      return null;
    }
    return next();
  }
}
