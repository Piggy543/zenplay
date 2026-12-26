import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'audio/playback.dart';
import 'library/song.dart';
import 'library/song_library.dart';

/// Postavlja se u main.dart, jer se player pokreće prije aplikacije.
final playbackProvider = Provider<Playback>(
  (ref) => throw UnimplementedError('playbackProvider nije postavljen'),
);

final songLibraryProvider = Provider<SongLibrary>(
  (ref) => const DeviceSongLibrary(),
);

final permissionProvider =
    AsyncNotifierProvider<PermissionNotifier, MusicPermission>(
      PermissionNotifier.new,
    );

class PermissionNotifier extends AsyncNotifier<MusicPermission> {
  SongLibrary get _library => ref.read(songLibraryProvider);

  @override
  Future<MusicPermission> build() async => await _library.hasPermission()
      ? MusicPermission.granted
      : MusicPermission.denied;

  Future<void> request() async {
    state = AsyncData(await _library.requestPermission());
  }

  /// Dopuštenje se može promijeniti u postavkama dok je aplikacija u pozadini.
  Future<void> recheck() async {
    final granted = await _library.hasPermission();
    if (granted) {
      state = const AsyncData(MusicPermission.granted);
    } else if (state.value == MusicPermission.granted) {
      state = const AsyncData(MusicPermission.denied);
    }
  }
}

final songsProvider = FutureProvider<List<Song>>(
  (ref) => ref.watch(songLibraryProvider).songs(),
  // Greška se odmah prikaže uz gumb za ponovni pokušaj.
  retry: (_, _) => null,
);
