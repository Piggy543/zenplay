import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../library/song.dart';
import 'playback.dart';
import 'saved_queue.dart';

const _queueKey = 'sessionQueue';
const _placeKey = 'sessionPlace';

/// Vraća zadnju pjesmu i mjesto u njoj, bez puštanja, i dalje ih pamti.
///
/// Red pjesama može biti velik, pa se sprema samo kad se promijeni. Mjesto se
/// sprema zasebno, svakih nekoliko sekundi i na svaku pauzu.
void rememberSession(
  Playback playback,
  SharedPreferencesWithCache preferences,
) {
  try {
    _restore(playback, preferences);
  } on Object catch (error) {
    // Neispravan zapis ne smije spriječiti pokretanje aplikacije.
    debugPrint('Zadnje sviranje nije vraćeno: $error');
  }

  var place = Duration.zero;
  var savedPlace = Duration.zero;
  SavedQueue? saved;

  void save() {
    final queue = playback.queueState;
    if (queue == null) {
      // Zadnja pjesma u redu je obrisana, pa se nema što nastaviti.
      saved = null;
      unawaited(preferences.remove(_queueKey));
      unawaited(preferences.remove(_placeKey));
      return;
    }
    if (!identical(queue.songs, saved?.songs) ||
        !identical(queue.order, saved?.order) ||
        queue.title != saved?.title ||
        queue.stopAfterEach != saved?.stopAfterEach) {
      unawaited(
        preferences.setString(
          _queueKey,
          jsonEncode({
            'songs': [for (final song in queue.songs) song.toMap()],
            'order': queue.order,
            'title': queue.title,
            'stopAfterEach': queue.stopAfterEach,
          }),
        ),
      );
    }
    saved = queue;
    savedPlace = place;
    unawaited(
      preferences.setString(
        _placeKey,
        jsonEncode({
          'position': queue.position,
          'finished': queue.finished,
          'ms': place.inMilliseconds,
        }),
      ),
    );
  }

  var song = playback.currentSong.value;
  playback.currentSong.addListener(() {
    // Preimenovana pjesma nastavlja svirati s istog mjesta.
    if (playback.currentSong.value?.id != song?.id) place = Duration.zero;
    song = playback.currentSong.value;
    save();
  });
  playback.upcoming.addListener(save);
  playback.stopAfterEach.addListener(save);
  playback.isPlaying.addListener(save);
  playback.position.listen((now) {
    place = now;
    if ((now - savedPlace).abs() >= const Duration(seconds: 5)) save();
  });
}

void _restore(Playback playback, SharedPreferencesWithCache preferences) {
  final queue = preferences.getString(_queueKey);
  final place = preferences.getString(_placeKey);
  if (queue == null || place == null) return;
  final queueMap = jsonDecode(queue) as Map<String, Object?>;
  final placeMap = jsonDecode(place) as Map<String, Object?>;
  final restored = playback.restore(
    SavedQueue(
      songs: [
        for (final song in queueMap['songs']! as List<Object?>)
          Song.fromMap(song! as Map<Object?, Object?>),
      ],
      order: (queueMap['order']! as List<Object?>).cast<int>(),
      position: placeMap['position']! as int,
      finished: placeMap['finished']! as bool,
      title: queueMap['title'] as String?,
      stopAfterEach: queueMap['stopAfterEach'] as bool? ?? false,
    ),
    Duration(milliseconds: placeMap['ms']! as int),
  );
  unawaited(
    restored.catchError((Object error) {
      debugPrint('Zadnje sviranje nije vraćeno: $error');
    }),
  );
}
