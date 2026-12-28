import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'audio/playback_modes.dart';
import 'audio/remember_session.dart';
import 'audio/start_playback.dart';
import 'home_widget/home_widget_link.dart';
import 'providers.dart';
import 'quiet/quiet_mode.dart';
import 'quiet/quiet_while_playing.dart';
import 'timer/sleep_timer.dart';
import 'ui/timer_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final playback = await startPlayback();
  final preferences = await SharedPreferencesWithCache.create(
    cacheOptions: const SharedPreferencesWithCacheOptions(),
  );
  rememberPlaybackModes(playback, preferences);
  rememberSession(playback, preferences);
  final timer = SleepTimer(playback);
  rememberFadeOut(timer, preferences);
  final quiet = QuietWhilePlaying(
    const DeviceQuietMode(),
    preferences,
    playback.isPlaying,
  );
  await quiet.refresh();
  HomeWidgetLink(
    playback,
    timer,
    onOpenTimer: _openTimer,
    onAttached: quiet.refresh,
  ).start();
  runApp(
    ProviderScope(
      overrides: [
        preferencesProvider.overrideWithValue(preferences),
        playbackProvider.overrideWithValue(playback),
        sleepTimerProvider.overrideWithValue(timer),
        quietProvider.overrideWithValue(quiet),
      ],
      child: const ZenPlayApp(),
    ),
  );
}

void _openTimer() {
  final navigator = navigatorKey.currentState;
  if (navigator == null) {
    // Widget je tek pokrenuo aplikaciju, pa prvi ekran još nije složen.
    WidgetsBinding.instance.addPostFrameCallback((_) => _openTimer());
  } else {
    showTimer(navigator);
  }
}
