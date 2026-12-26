import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'audio/start_playback.dart';
import 'providers.dart';
import 'quiet/quiet_mode.dart';
import 'quiet/quiet_while_playing.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final playback = await startPlayback();
  final quiet = QuietWhilePlaying(
    const DeviceQuietMode(),
    await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(),
    ),
    playback.isPlaying,
  );
  await quiet.refresh();
  runApp(
    ProviderScope(
      overrides: [
        playbackProvider.overrideWithValue(playback),
        quietProvider.overrideWithValue(quiet),
      ],
      child: const ZenPlayApp(),
    ),
  );
}
