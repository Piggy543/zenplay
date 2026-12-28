import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenplay/audio/saved_queue.dart';
import 'package:zenplay/home_widget/home_widget_link.dart';
import 'package:zenplay/timer/sleep_timer.dart';

import 'fakes.dart';

void main() {
  const channel = MethodChannel('hr.zenplay/widget');
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  late FakePlayback playback;
  late SleepTimer timer;
  late List<MethodCall> sent;
  late int timerOpened;
  late int attached;

  setUp(() {
    playback = FakePlayback();
    timer = SleepTimer(playback);
    sent = [];
    timerOpened = 0;
    attached = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      sent.add(call);
      return null;
    });
    HomeWidgetLink(
      playback,
      timer,
      onOpenTimer: () => timerOpened++,
      onAttached: () => attached++,
    ).start();
  });
  tearDown(() {
    timer.cancel();
    messenger.setMockMethodCallHandler(channel, null);
  });

  Future<void> tap(String command) => messenger.handlePlatformMessage(
    channel.name,
    channel.codec.encodeMethodCall(MethodCall(command)),
    null,
  );

  Future<Map<Object?, Object?>> shown() async {
    await pumpEventQueue();
    return sent.lastWhere((call) => call.method == 'update').arguments
        as Map<Object?, Object?>;
  }

  test('prazan widget dok ništa nije odabrano, a zatim što svira', () async {
    expect((await shown())['songId'], isNull);
    expect(sent.map((call) => call.method), contains('ready'));

    await playback.playSongs(testSongs, index: 1, title: 'Meditacije');
    final state = await shown();
    expect(state['songId'], 1);
    expect(state['title'], 'Druga');
    expect(state['from'], 'Meditacije');
    expect(state['playing'], isTrue);
    expect(state['stopAfterCurrent'], isFalse);
    expect(state['timerMs'], isNull);
  });

  test('više promjena odjednom šalje se samo jednom', () async {
    await pumpEventQueue();
    sent.clear();
    playback.currentSong.value = testSongs[0];
    playback.isPlaying.value = true;
    playback.stopAfterCurrent.value = true;
    await pumpEventQueue();
    expect(sent, hasLength(1));
  });

  test('timer šalje preostalo vrijeme, a nakon poništavanja ništa', () async {
    timer.start(const Duration(minutes: 5));
    expect((await shown())['timerMs'], closeTo(300000, 1000));
    timer.cancel();
    expect((await shown())['timerMs'], isNull);
  });

  test('gumbi upravljaju sviranjem', () async {
    await tap('toggle');
    expect(playback.isPlaying.value, isTrue);
    await tap('toggle');
    expect(playback.isPlaying.value, isFalse);
    await tap('stopOn');
    expect(playback.stopAfterCurrent.value, isTrue);
    await tap('stopOff');
    expect(playback.stopAfterCurrent.value, isFalse);
    await tap('openTimer');
    expect(timerOpened, 1);
  });

  test(
    '"Pusti samo ovu pjesmu" pušta prikazanu i nakon kraja playliste',
    () async {
      playback.queueState = SavedQueue(
        songs: testSongs,
        order: const [0, 1, 2],
        position: 2,
        finished: true,
      );
      await tap('playOnlyThis');
      expect(playback.isPlaying.value, isTrue);
      expect(playback.stopAfterCurrent.value, isTrue);
      expect(playback.soughtTo, Duration.zero);
    },
  );

  test('naknadno spojen Android ponovno dobije stanje', () async {
    await pumpEventQueue();
    sent.clear();
    await tap('attached');
    await pumpEventQueue();
    expect(attached, 1);
    expect(sent.map((call) => call.method), ['ready', 'update']);
  });
}
