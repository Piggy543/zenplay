import 'package:flutter/services.dart';

import 'song.dart';

enum MusicPermission {
  granted,
  denied,

  /// Android više ne prikazuje upit; dopuštenje se daje samo u postavkama.
  blocked,
}

abstract interface class SongLibrary {
  Future<bool> hasPermission();
  Future<MusicPermission> requestPermission();
  Future<void> openSettings();
  Future<List<Song>> songs();
}

/// Čita pjesme iz Androidove medijske baze (SongLibraryChannel.kt).
class DeviceSongLibrary implements SongLibrary {
  const DeviceSongLibrary();

  static const _channel = MethodChannel('hr.zenplay/songs');

  @override
  Future<bool> hasPermission() async =>
      await _channel.invokeMethod<bool>('hasPermission') ?? false;

  @override
  Future<MusicPermission> requestPermission() async {
    final name = await _channel.invokeMethod<String>('requestPermission');
    return MusicPermission.values.byName(name!);
  }

  @override
  Future<void> openSettings() => _channel.invokeMethod('openSettings');

  @override
  Future<List<Song>> songs() async {
    final rows = await _channel.invokeListMethod<Map<Object?, Object?>>(
      'songs',
    );
    return [for (final row in rows!) Song.fromMap(row)];
  }
}
