import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'audio/start_playback.dart';
import 'providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final playback = await startPlayback();
  runApp(
    ProviderScope(
      overrides: [playbackProvider.overrideWithValue(playback)],
      child: const ZenPlayApp(),
    ),
  );
}
