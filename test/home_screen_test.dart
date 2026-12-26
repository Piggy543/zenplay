import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zenplay/app.dart';
import 'package:zenplay/library/song_library.dart';
import 'package:zenplay/providers.dart';
import 'package:zenplay/quiet/quiet_while_playing.dart';

import 'fakes.dart';

void main() {
  late FakeSongLibrary library;
  late FakePlayback playback;
  late FakeQuietMode quietMode;

  setUp(() {
    library = FakeSongLibrary();
    playback = FakePlayback();
    quietMode = FakeQuietMode();
  });

  Future<void> open(WidgetTester tester) async {
    final quiet = QuietWhilePlaying(
      quietMode,
      await emptyPreferences(),
      playback.isPlaying,
    );
    await quiet.refresh();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          songLibraryProvider.overrideWithValue(library),
          playbackProvider.overrideWithValue(playback),
          quietProvider.overrideWithValue(quiet),
        ],
        child: const ZenPlayApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('dodir na pjesmu je pušta i otvara kontrole', (tester) async {
    await open(tester);
    expect(find.text('Sve pjesme · 3 pjesme'), findsOneWidget);
    expect(find.text('Stani nakon ove pjesme'), findsNothing);

    await tester.tap(find.text('Druga'));
    await tester.pumpAndSettle();
    expect(playback.currentSong.value, testSongs[1]);
    expect(find.text('1:05'), findsOneWidget);

    await tester.tap(find.text('Stani nakon ove pjesme'));
    expect(playback.stopAfterCurrent.value, isTrue);

    await tester.tap(find.byTooltip('Pauziraj'));
    await tester.pumpAndSettle();
    expect(playback.isPlaying.value, isFalse);
    expect(find.byTooltip('Sviraj'), findsOneWidget);
  });

  testWidgets('traži dopuštenje pa prikazuje pjesme', (tester) async {
    library.granted = false;
    await open(tester);
    expect(find.text('Prva'), findsNothing);

    await tester.tap(find.text('Dopusti'));
    await tester.pumpAndSettle();
    expect(find.text('Prva'), findsOneWidget);
  });

  testWidgets('odbijeno dopuštenje vodi u postavke', (tester) async {
    library
      ..granted = false
      ..answer = MusicPermission.blocked;
    await open(tester);
    await tester.tap(find.text('Dopusti'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Otvori postavke'));
    expect(library.settingsOpened, 1);

    library.granted = true;
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Prva'), findsOneWidget);
  });

  testWidgets('bez pjesama objašnjava što napraviti', (tester) async {
    library.found = [];
    await open(tester);
    expect(find.text('Nema pjesama'), findsOneWidget);
  });

  testWidgets('nakon greške se može pokušati ponovno', (tester) async {
    library.error = StateError('nema baze');
    await open(tester);
    expect(find.text('Popis pjesama nije učitan'), findsOneWidget);

    library.error = null;
    await tester.tap(find.text('Pokušaj ponovno'));
    await tester.pumpAndSettle();
    expect(find.text('Prva'), findsOneWidget);
  });

  testWidgets('utišavanje objašnjava dopuštenje i otvara postavke', (
    tester,
  ) async {
    quietMode.access = false;
    await open(tester);
    await tester.tap(find.byTooltip('Postavke'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Otvori postavke'));
    await tester.pumpAndSettle();
    expect(quietMode.settingsOpened, 1);
    expect(quietMode.calls, isEmpty);
  });

  testWidgets('utišavanje je nedostupno na starijem Androidu', (tester) async {
    quietMode.supported = false;
    await open(tester);
    await tester.tap(find.byTooltip('Postavke'));
    await tester.pumpAndSettle();
    expect(find.text('Radi na Androidu 10 i novijem.'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
  });
}
