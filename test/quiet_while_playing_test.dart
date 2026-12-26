import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenplay/quiet/quiet_while_playing.dart';

import 'fakes.dart';

void main() {
  late FakeQuietMode mode;
  late ValueNotifier<bool> playing;
  late QuietWhilePlaying quiet;

  setUp(() async {
    mode = FakeQuietMode();
    playing = ValueNotifier(false);
    quiet = QuietWhilePlaying(mode, await emptyPreferences(), playing);
    await quiet.refresh();
  });

  test('utišava samo dok svira', () async {
    await quiet.setEnabled(true);
    expect(mode.calls, isEmpty);
    playing.value = true;
    playing.value = false;
    expect(mode.calls, [true, false]);
  });

  test('isključena opcija ne dira zvukove', () {
    playing.value = true;
    playing.value = false;
    expect(mode.calls, isEmpty);
  });

  test('promjena opcije usred pjesme vrijedi odmah', () async {
    playing.value = true;
    await quiet.setEnabled(true);
    await quiet.setEnabled(false);
    expect(mode.calls, [true, false]);
  });

  test('bez dopuštenja se uključi tek nakon povratka iz postavki', () async {
    mode.access = false;
    expect(await quiet.setEnabled(true), isFalse);
    expect(quiet.enabled.value, isFalse);

    await quiet.requestAccess();
    mode.access = true;
    await quiet.refresh();
    expect(quiet.enabled.value, isTrue);
  });

  test('oduzeto dopuštenje isključuje opciju', () async {
    await quiet.setEnabled(true);
    mode.access = false;
    await quiet.refresh();
    expect(quiet.enabled.value, isFalse);
  });
}
