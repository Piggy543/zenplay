import 'package:shared_preferences/shared_preferences.dart';

import 'playback.dart';

/// Vraća zadnji način sviranja i sprema svaku promjenu.
void rememberPlaybackModes(
  Playback playback,
  SharedPreferencesWithCache preferences,
) {
  playback
    ..setShuffle(preferences.getBool('shuffle') ?? false)
    ..setRepeat(preferences.getBool('repeat') ?? false);
  playback.shuffle.addListener(
    () => preferences.setBool('shuffle', playback.shuffle.value),
  );
  playback.repeat.addListener(
    () => preferences.setBool('repeat', playback.repeat.value),
  );
}
