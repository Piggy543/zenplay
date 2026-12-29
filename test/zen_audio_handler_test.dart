import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';
import 'package:zenplay/audio/zen_audio_handler.dart';
import 'package:zenplay/library/song.dart';

/// Pravi just_audio, a umjesto Androida lažni player koji odgovara sa
/// zakašnjenjem, kao na mobitelu.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Device device;
  late ZenAudioHandler playback;
  final songs = [
    for (var id = 0; id < 3; id++)
      Song(id: id, uri: Uri.parse('content://pjesme/$id'), title: '$id'),
  ];

  setUp(() {
    JustAudioPlatform.instance = device = _Device();
    playback = ZenAudioHandler();
  });

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 200));

  Future<void> expectSounds(int id) async {
    await settle();
    expect(playback.isPlaying.value, isTrue, reason: 'gumb');
    expect(playback.currentSong.value?.id, id);
    expect(device.sounding, 'content://pjesme/$id');
  }

  test('dvostruki dodir pušta glazbu', () async {
    unawaited(playback.playSongs(songs));
    await Future<void>.delayed(const Duration(milliseconds: 8));
    unawaited(playback.playSongs(songs));
    await expectSounds(0);
  });

  test('nakon stop i play odmah druga pjesma', () async {
    await playback.playSongs(songs);
    await playback.stop();
    unawaited(playback.play());
    await Future<void>.delayed(const Duration(milliseconds: 8));
    unawaited(playback.playSongs(songs, index: 1));
    await expectSounds(1);
  });

  test('nakon gašenja playera sviraj nastavlja istu pjesmu', () async {
    await playback.playSongs(songs, index: 1);
    await playback.stop();
    await playback.play();
    await expectSounds(1);
  });

  test('brzo preskakanje pušta samo zadnju pjesmu', () async {
    await playback.playSongs(songs);
    unawaited(playback.skipToNext());
    unawaited(playback.skipToNext());
    await expectSounds(2);
  });

  test('gašenje usred učitavanja ne pušta glazbu', () async {
    unawaited(playback.playSongs(songs));
    await Future<void>.delayed(const Duration(milliseconds: 8));
    await playback.stop();
    await settle();
    expect(playback.isPlaying.value, isFalse);
    expect(device.sounding, isNull);
    await playback.play();
    await expectSounds(0);
  });

  test('zaglavljen player oporavi se na sljedeći dodir', () async {
    device.failNextLoad = true;
    await playback.playSongs(songs);
    await expectSounds(0);
  });

  test('sviraj ne vraća zaustavljanje isključeno za ovu pjesmu', () async {
    await playback.playSongs(songs, stopAfterEach: true);
    playback.setStopAfterCurrent(false);
    await playback.stop();
    await playback.play();
    expect(playback.stopAfterCurrent.value, isFalse);
  });
}

class _Device extends JustAudioPlatform {
  _Player? player;
  bool failNextLoad = false;

  String? get sounding =>
      player != null && player!.playing && player!.ready ? player!.uri : null;

  @override
  Future<AudioPlayerPlatform> init(InitRequest request) async {
    await _delay();
    return player = _Player(this, request.id);
  }

  @override
  Future<DisposePlayerResponse> disposePlayer(
    DisposePlayerRequest request,
  ) async {
    await _delay();
    if (player?.id == request.id) player = null;
    return DisposePlayerResponse();
  }
}

Future<void> _delay() => Future<void>.delayed(const Duration(milliseconds: 2));

class _Player extends AudioPlayerPlatform {
  _Player(this.device, super.id);

  final _Device device;
  final _events = StreamController<PlaybackEventMessage>.broadcast();
  bool playing = false;
  bool ready = false;
  String? uri;

  void _emit(ProcessingStateMessage state) => _events.add(
    PlaybackEventMessage(
      processingState: state,
      updateTime: DateTime.now(),
      updatePosition: Duration.zero,
      bufferedPosition: Duration.zero,
      duration: const Duration(minutes: 1),
      icyMetadata: null,
      currentIndex: 0,
      androidAudioSessionId: null,
    ),
  );

  @override
  Stream<PlaybackEventMessage> get playbackEventMessageStream => _events.stream;

  @override
  Future<LoadResponse> load(LoadRequest request) async {
    ready = false;
    _emit(ProcessingStateMessage.loading);
    await _delay();
    if (device.failNextLoad) {
      device.failNextLoad = false;
      throw PlatformException(code: 'abort', message: 'Connection aborted');
    }
    final list = request.audioSourceMessage as ConcatenatingAudioSourceMessage;
    uri = (list.children.single as UriAudioSourceMessage).uri;
    ready = true;
    _emit(ProcessingStateMessage.ready);
    return LoadResponse(duration: const Duration(minutes: 1));
  }

  @override
  Future<PlayResponse> play(PlayRequest request) async {
    await _delay();
    playing = true;
    return PlayResponse();
  }

  @override
  Future<PauseResponse> pause(PauseRequest request) async {
    await _delay();
    playing = false;
    return PauseResponse();
  }

  @override
  Future<SetVolumeResponse> setVolume(SetVolumeRequest request) async {
    await _delay();
    return SetVolumeResponse();
  }

  @override
  Future<SetSpeedResponse> setSpeed(SetSpeedRequest request) async {
    await _delay();
    return SetSpeedResponse();
  }

  @override
  Future<SetPitchResponse> setPitch(SetPitchRequest request) async =>
      SetPitchResponse();

  @override
  Future<SetSkipSilenceResponse> setSkipSilence(
    SetSkipSilenceRequest request,
  ) async => SetSkipSilenceResponse();

  @override
  Future<SetLoopModeResponse> setLoopMode(SetLoopModeRequest request) async {
    await _delay();
    return SetLoopModeResponse();
  }

  @override
  Future<SetShuffleModeResponse> setShuffleMode(
    SetShuffleModeRequest request,
  ) async {
    await _delay();
    return SetShuffleModeResponse();
  }

  @override
  Future<SetAndroidAudioAttributesResponse> setAndroidAudioAttributes(
    SetAndroidAudioAttributesRequest request,
  ) async => SetAndroidAudioAttributesResponse();

  @override
  Future<SeekResponse> seek(SeekRequest request) async => SeekResponse();
}
