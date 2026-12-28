import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zenplay/app.dart';
import 'package:zenplay/backup/backup_files.dart';
import 'package:zenplay/library/song.dart';
import 'package:zenplay/library/song_library.dart';
import 'package:zenplay/playlists/playlist.dart';
import 'package:zenplay/playlists/playlists.dart';
import 'package:zenplay/providers.dart';
import 'package:zenplay/quiet/quiet_while_playing.dart';
import 'package:zenplay/timer/sleep_timer.dart';
import 'package:zenplay/ui/mini_player.dart';

import 'fakes.dart';

void main() {
  late FakeSongLibrary library;
  late FakePlayback playback;
  late FakeQuietMode quietMode;
  late FakeBackupFiles files;
  final dialogField = find.descendant(
    of: find.byType(AlertDialog),
    matching: find.byType(TextField),
  );

  setUp(() {
    library = FakeSongLibrary();
    playback = FakePlayback();
    quietMode = FakeQuietMode();
    files = FakeBackupFiles();
  });

  Future<void> open(WidgetTester tester) async {
    // Dovoljno visok ekran da player stane bez pomicanja.
    tester.view
      ..physicalSize = const Size(400, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final preferences = await emptyPreferences();
    final quiet = QuietWhilePlaying(quietMode, preferences, playback.isPlaying);
    await quiet.refresh();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          songLibraryProvider.overrideWithValue(library),
          playbackProvider.overrideWithValue(playback),
          quietProvider.overrideWithValue(quiet),
          backupFilesProvider.overrideWithValue(files),
          preferencesProvider.overrideWithValue(preferences),
          sleepTimerProvider.overrideWithValue(SleepTimer(playback)),
        ],
        child: const ZenPlayApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openSongs(WidgetTester tester) async {
    await open(tester);
    await tester.tap(find.text('Sve pjesme'));
    await tester.pumpAndSettle();
  }

  testWidgets('dodir na pjesmu je pušta, a traka otvara player', (
    tester,
  ) async {
    await openSongs(tester);
    await tester.tap(find.text('Druga'));
    await tester.pumpAndSettle();
    expect(playback.currentSong.value, testSongs[1]);

    await tester.tap(find.text('Druga').last);
    await tester.pumpAndSettle();
    expect(find.text('1:05'), findsOneWidget);

    await tester.tap(find.text('Stani nakon ove pjesme'));
    await tester.tap(find.byTooltip('Nasumično'));
    await tester.tap(find.byTooltip('Ponavljaj'));
    expect(playback.stopAfterCurrent.value, isTrue);
    expect(playback.shuffle.value, isTrue);
    expect(playback.repeat.value, isTrue);

    await tester.tap(find.byTooltip('Pauziraj'));
    await tester.pumpAndSettle();
    expect(playback.isPlaying.value, isFalse);
    expect(find.byTooltip('Sviraj'), findsOneWidget);
  });

  testWidgets('izrada, sviranje i brisanje playliste', (tester) async {
    await open(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Nova playlista'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Za spavanje');
    await tester.pump();
    await tester.tap(find.text('Spremi'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Odaberi pjesme'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Treća'));
    await tester.enterText(find.byType(TextField), 'prv');
    await tester.pumpAndSettle();
    expect(find.text('Druga'), findsNothing);
    await tester.tap(find.text('Prva'));
    await tester.pump();
    await tester.tap(find.text('Spremi'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sviraj playlistu'));
    await tester.pumpAndSettle();
    expect(playback.queue, [testSongs[2], testSongs[0]]);
    expect(playback.playingFrom.value, 'Za spavanje');

    // Povlačenje prve pjesme ispod druge mijenja redoslijed.
    await tester.timedDrag(
      find.byIcon(Icons.drag_handle).first,
      const Offset(0, 90),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sviraj playlistu'));
    expect(playback.queue, [testSongs[0], testSongs[2]]);

    await tester.tap(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byTooltip('Više mogućnosti'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Obriši playlistu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Obriši'));
    await tester.pumpAndSettle();
    expect(find.text('Još nema playlista'), findsOneWidget);
  });

  testWidgets('playlista može uvijek stati nakon svake pjesme', (tester) async {
    await openSongs(tester);
    await tester.tap(find.byTooltip('Više mogućnosti').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dodaj u omiljene'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Playliste'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Omiljene'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sviraj playlistu'));
    await tester.pumpAndSettle();
    expect(playback.stopAfterCurrent.value, isFalse);

    // Vrijedi odmah i za pjesmu koja već svira.
    await tester.tap(find.text('Uvijek stani nakon svake pjesme'));
    await tester.pumpAndSettle();
    expect(playback.stopAfterCurrent.value, isTrue);
    await tester.tap(find.byType(MiniPlayer));
    await tester.pumpAndSettle();
    expect(find.text('Uvijek na ovoj playlisti'), findsOneWidget);

    // Ostali popisi sviraju bez zaustavljanja, a playlista pamti postavku.
    await playback.playSongs(testSongs);
    expect(playback.stopAfterCurrent.value, isFalse);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sviraj playlistu'));
    await tester.pumpAndSettle();
    expect(playback.stopAfterCurrent.value, isTrue);
  });

  testWidgets('obrisana datoteka je označena i ne svira', (tester) async {
    await openSongs(tester);
    for (final row in [0, 1]) {
      await tester.tap(find.byTooltip('Više mogućnosti').at(row));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dodaj na playlistu'));
      await tester.pumpAndSettle();
      if (row == 0) {
        await tester.tap(find.text('Nova playlista'));
        await tester.pumpAndSettle();
        await tester.enterText(dialogField, 'Vožnja');
        await tester.pump();
        await tester.tap(find.text('Spremi'));
      } else {
        await tester.tap(find.text('Vožnja'));
      }
      await tester.pumpAndSettle();
    }

    library.found = [testSongs[1]];
    await tester.tap(find.byTooltip('Osvježi popis'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Playliste'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Vožnja'));
    await tester.pumpAndSettle();
    expect(find.text('Datoteke više nema na mobitelu'), findsOneWidget);
    await tester.tap(find.text('Sviraj playlistu'));
    expect(playback.queue, [testSongs[1]]);
  });

  testWidgets('timer prima točan broj minuta i može se poništiti', (
    tester,
  ) async {
    await openSongs(tester);
    await tester.tap(find.text('Prva'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Prva').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Timer'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '3,5');
    await tester.pump();
    expect(find.text('= 3 min 30 s'), findsOneWidget);
    await tester.tap(find.text('Pokreni timer'));
    await tester.pump();
    expect(find.text('3:30'), findsOneWidget);

    await tester.tap(find.text('Poništi timer'));
    await tester.pumpAndSettle();
    expect(find.text('3:30'), findsNothing);
  });

  testWidgets('traži dopuštenje pa prikazuje pjesme', (tester) async {
    library.granted = false;
    await openSongs(tester);
    expect(find.text('Prva'), findsNothing);

    await tester.tap(find.text('Dopusti'));
    await tester.pumpAndSettle();
    expect(find.text('Prva'), findsOneWidget);
  });

  testWidgets('odbijeno dopuštenje vodi u postavke', (tester) async {
    library
      ..granted = false
      ..answer = MusicPermission.blocked;
    await openSongs(tester);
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
    await openSongs(tester);
    expect(find.text('Nema pjesama'), findsOneWidget);
  });

  testWidgets('nakon greške se može pokušati ponovno', (tester) async {
    library.error = StateError('nema baze');
    await openSongs(tester);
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
    await tester.tap(find.byType(Switch).first);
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
    expect(tester.widget<Switch>(find.byType(Switch).first).onChanged, isNull);
  });

  testWidgets('odabrani izgled vrijedi odmah', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('Postavke'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tamni'));
    await tester.pumpAndSettle();
    final context = tester.element(find.text('Izgled'));
    expect(Theme.of(context).brightness, Brightness.dark);
  });

  testWidgets('Androidove tipke na dnu vide se u obje teme', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('Postavke'));
    await tester.pumpAndSettle();
    for (final (theme, icons) in [
      ('Svijetli', Brightness.dark),
      ('Tamni', Brightness.light),
    ]) {
      await tester.tap(find.text(theme));
      await tester.pumpAndSettle();
      expect(
        SystemChrome.latestStyle?.systemNavigationBarIconBrightness,
        icons,
        reason: theme,
      );
    }
  });

  testWidgets('pretraga u svim pjesmama pušta pronađenu pjesmu', (
    tester,
  ) async {
    await openSongs(tester);
    await tester.enterText(find.byType(TextField), 'treca');
    await tester.pumpAndSettle();
    expect(find.text('Prva'), findsNothing);
    await tester.tap(find.text('Treća'));
    await tester.pumpAndSettle();
    expect(playback.currentSong.value, testSongs[2]);
    expect(playback.queue, testSongs);

    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.pumpAndSettle();
    expect(find.text('Nema takve pjesme'), findsOneWidget);
    await tester.tap(find.byTooltip('Očisti pretragu'));
    await tester.pumpAndSettle();
    expect(find.text('Prva'), findsOneWidget);
  });

  testWidgets('preimenovana pjesma se vidi u popisu i u playeru', (
    tester,
  ) async {
    await openSongs(tester);
    await tester.tap(find.text('Prva'));
    await tester.pumpAndSettle();

    Future<void> rename(String name) async {
      await tester.tap(find.byTooltip('Više mogućnosti').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Preimenuj pjesmu'));
      await tester.pumpAndSettle();
      await tester.enterText(dialogField, name);
      await tester.pump();
      await tester.tap(find.text('Spremi'));
      await tester.pumpAndSettle();
    }

    // Zadnja u popisu je Treća.
    await rename('Druga');
    expect(
      find.text('U istoj mapi već postoji datoteka s tim nazivom'),
      findsOneWidget,
    );
    library.allowRename = false;
    await rename('Čaj');
    expect(find.text('Naziv nije promijenjen'), findsOneWidget);
    expect(find.text('Treća'), findsOneWidget);

    library.allowRename = true;
    await tester.tap(find.text('Treća'));
    await rename('Čaj');
    expect(find.text('Treća'), findsNothing);
    expect(find.text('Čaj'), findsNWidgets(2));
    expect(playback.currentSong.value!.title, 'Čaj');
  });

  testWidgets('dugačak naziv klizi do kraja dok pjesma svira', (tester) async {
    const title = 'Izvođač s dugim imenom - Pjesma s još dužim nazivom (uživo)';
    library.found = [Song(id: 1, uri: Uri(), title: title)];
    await openSongs(tester);
    await tester.tap(find.text(title));
    await tester.pump();
    await tester.pump();

    final sliding = find.text(title).last;
    final before = tester.getTopLeft(sliding).dx;
    final screen = tester.getRect(find.byType(Scaffold).first);
    expect(tester.getTopRight(sliding).dx, greaterThan(screen.right));
    var end = double.infinity;
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 500));
      end = min(end, tester.getTopRight(sliding).dx);
    }
    expect(end, lessThan(screen.right));

    // Na pauzi miruje, pa se testni ekran može smiriti.
    playback.isPlaying.value = false;
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text(title).last).dx, before);
  });

  testWidgets('sviraj sve i nasumično određuju način sviranja', (tester) async {
    await openSongs(tester);
    await tester.tap(find.text('Nasumično'));
    await tester.pumpAndSettle();
    expect(playback.shuffle.value, isTrue);
    await tester.tap(find.text('Sviraj sve'));
    await tester.pumpAndSettle();
    expect(playback.shuffle.value, isFalse);
    expect(playback.queue, testSongs);
  });

  testWidgets('playlista svira iz popisa, a maknuta pjesma se vraća', (
    tester,
  ) async {
    await open(tester);
    ProviderScope.containerOf(tester.element(find.byType(MaterialApp)))
        .read(playlistsProvider.notifier)
        .create('Vožnja', songs: testSongs);
    await tester.pumpAndSettle();
    expect(find.text('3 pjesme · 9 min'), findsOneWidget);
    await tester.tap(find.byTooltip('Sviraj playlistu'));
    await tester.pumpAndSettle();
    expect(playback.queue, testSongs);
    expect(playback.playingFrom.value, 'Vožnja');

    await tester.tap(find.text('Vožnja'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Druga'),
        matching: find.byTooltip('Više mogućnosti'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Makni s playliste'));
    await tester.pumpAndSettle();
    expect(find.text('Druga'), findsNothing);
    await tester.tap(find.text('Poništi'));
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.text('Druga')).dy,
      lessThan(tester.getCenter(find.text('Treća')).dy),
    );
  });

  testWidgets('pjesma se iz playliste doda u omiljene i briše s mobitela', (
    tester,
  ) async {
    await open(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    container
        .read(playlistsProvider.notifier)
        .create('Vožnja', songs: testSongs);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vožnja'));
    await tester.pumpAndSettle();
    Future<void> choose(String action) async {
      await tester.tap(
        find.descendant(
          of: find.widgetWithText(ListTile, 'Druga'),
          matching: find.byTooltip('Više mogućnosti'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
    }

    await choose('Dodaj u omiljene');
    expect(
      container.read(playlistsProvider.notifier).isFavorite(testSongs[1]),
      isTrue,
    );

    await choose('Obriši s mobitela');
    expect(find.text('Obrisati „Druga”?'), findsOneWidget);
    await tester.tap(find.text('Odustani'));
    await tester.pumpAndSettle();
    expect(library.found, testSongs);

    await choose('Obriši s mobitela');
    await tester.tap(find.text('Obriši'));
    await tester.pumpAndSettle();
    expect(find.text('Pjesma je obrisana s mobitela'), findsOneWidget);
    expect(find.text('Druga'), findsNothing);
    expect(library.found, [testSongs[0], testSongs[2]]);
    expect(container.read(playlistsProvider).first.songs, isEmpty);
  });

  testWidgets('omiljene, sigurnosna kopija i vraćanje', (tester) async {
    await openSongs(tester);
    await tester.tap(find.byTooltip('Više mogućnosti').at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dodaj u omiljene'));
    await tester.pumpAndSettle();

    Future<void> settings(String action) async {
      await tester.tap(find.byTooltip('Postavke'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
    }

    await settings('Spremi playliste u datoteku');
    expect(find.text('Kopija je spremljena'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // Pjesma se makne iz omiljenih u playeru, a kopija je vrati.
    await tester.tap(find.text('Druga'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Druga').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Makni iz omiljenih'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Dodaj u omiljene'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Playliste'));
    await tester.pumpAndSettle();
    expect(find.text('Još nema playlista'), findsOneWidget);

    await settings('Vrati playliste iz datoteke');
    await tester.tap(find.text('Vrati'));
    await tester.pumpAndSettle();
    expect(find.text('Playliste su vraćene'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Omiljene'), findsOneWidget);

    files.content = '{}';
    await settings('Vrati playliste iz datoteke');
    expect(find.text('Ova datoteka nije kopija iz ZenPlaya'), findsOneWidget);
  });

  testWidgets('prazne omiljene se vide i u njih se mogu dodati pjesme', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Još nema playlista'), findsOneWidget);
    await tester.tap(find.text('Omiljene'));
    await tester.pumpAndSettle();
    expect(find.text('Još nema omiljenih pjesama'), findsOneWidget);
    await tester.tap(find.text('Odaberi pjesme'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Druga'));
    await tester.pump();
    await tester.tap(find.text('Spremi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sviraj playlistu'));
    expect(playback.queue, [testSongs[1]]);
  });

  testWidgets('crteži stanu na mali ekran i uz povećan tekst', (tester) async {
    library.granted = false;
    await open(tester);
    tester.view.physicalSize = const Size(640, 320);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Nova playlista'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sve pjesme'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Dopusti'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dopusti'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.pumpAndSettle();
    expect(find.text('Nema takve pjesme'), findsOneWidget);
  });

  testWidgets('pretraga ostaje, a nova pjesma dođe sama', (tester) async {
    await openSongs(tester);
    await tester.enterText(find.byType(TextField), 'a');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Playliste'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sve pjesme'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'a'), findsOneWidget);

    library.found = [
      ...testSongs,
      Song(id: 7, uri: Uri(), title: 'Nova pjesma'),
    ];
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Nova pjesma'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'a'), findsOneWidget);
  });

  testWidgets('dodir na pjesmu koja svira otvara player', (tester) async {
    await openSongs(tester);
    await tester.tap(find.text('Druga'));
    await tester.pumpAndSettle();
    playback.queue = [];
    // Roza označava ono što upravo svira.
    final row = tester.widget<ListTile>(
      find.widgetWithText(ListTile, 'Druga').first,
    );
    final colors = Theme.of(tester.element(find.byType(ListTile).first));
    expect(row.selected, isTrue);
    expect(row.selectedColor, colors.colorScheme.tertiary);
    await tester.tap(find.text('Druga').first);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Prethodna pjesma'), findsOneWidget);
    expect(playback.queue, isEmpty, reason: 'ne kreće ispočetka');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // Ista pjesma na playlisti pokreće playlistu.
    ProviderScope.containerOf(tester.element(find.byType(MaterialApp)))
        .read(playlistsProvider.notifier)
        .create('Vožnja', songs: testSongs.sublist(1));
    await tester.tap(find.text('Playliste'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vožnja'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Druga').first);
    await tester.pumpAndSettle();
    expect(playback.queue, testSongs.sublist(1));

    await tester.tap(find.byTooltip('Timer'));
    await tester.pumpAndSettle();
    expect(find.text('Pokreni timer'), findsOneWidget);
  });

  testWidgets('izlaz iz odabira pjesama pita za spremanje', (tester) async {
    await open(tester);
    Future<void> pickAndLeave(String song) async {
      await tester.tap(find.byTooltip('Odaberi pjesme'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(song));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Spremiti odabir pjesama?'), findsOneWidget);
    }

    await tester.tap(find.text('Omiljene'));
    await tester.pumpAndSettle();
    await pickAndLeave('Druga');
    await tester.tap(find.text('Odbaci'));
    await tester.pumpAndSettle();
    expect(find.text('Još nema omiljenih pjesama'), findsOneWidget);

    await pickAndLeave('Druga');
    await tester.tap(find.text('Spremi').last);
    await tester.pumpAndSettle();
    expect(find.text('1 pjesma'), findsOneWidget);

    // Bez promjena se izlazi odmah.
    await tester.tap(find.byTooltip('Odaberi pjesme'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('1 pjesma'), findsOneWidget);
  });

  testWidgets('promjena omiljenih se može poništiti', (tester) async {
    await openSongs(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    container.read(playlistsProvider.notifier).setSongs(favoritesId, testSongs);
    Future<void> choose(String action) async {
      await tester.tap(find.byTooltip('Više mogućnosti').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
    }

    List<Song> favorites() => container.read(playlistsProvider).single.songs;
    // Prva po abecedi je i prva u popisu.
    final first = testSongs.first;
    await choose('Makni iz omiljenih');
    expect(find.text('Maknuto iz omiljenih'), findsOneWidget);
    expect(favorites(), isNot(contains(first)));
    await tester.tap(find.text('Poništi'));
    await tester.pumpAndSettle();
    expect(favorites(), testSongs);
  });

  testWidgets('pretraga i redanje playliste', (tester) async {
    await open(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    final [first, second, third] = testSongs;
    container
        .read(playlistsProvider.notifier)
        .create('Vožnja', songs: [third, first, second]);
    List<Song> songs() => container.read(playlistsProvider).single.songs;
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vožnja'));
    await tester.pumpAndSettle();

    // Pronađena pjesma pušta cijelu playlistu, a miče se baš ona.
    await tester.enterText(find.byType(TextField), 'dru');
    await tester.pumpAndSettle();
    expect(find.text('Prva'), findsNothing);
    expect(find.byIcon(Icons.drag_handle), findsNothing);
    await tester.tap(find.text('Druga'));
    await tester.pumpAndSettle();
    expect(playback.queue, [third, first, second]);
    expect(playback.currentSong.value, second);
    await tester.tap(
      find.descendant(
        of: find.byType(ListTile),
        matching: find.byTooltip('Više mogućnosti'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Makni s playliste'));
    await tester.pumpAndSettle();
    expect(songs(), [third, first]);
    expect(find.text('Nema takve pjesme'), findsOneWidget);
    await tester.tap(find.text('Poništi'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Očisti pretragu'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Poredaj playlistu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Po nazivu'));
    await tester.pumpAndSettle();
    expect(songs(), [second, first, third]);
    await tester.tap(find.text('Poništi'));
    await tester.pumpAndSettle();
    expect(songs(), [third, first, second]);
  });

  testWidgets('playliste se povlače na novo mjesto', (tester) async {
    await open(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    final playlists = container.read(playlistsProvider.notifier)
      ..create('Prva lista')
      ..toggleFavorite(testSongs.first);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Promijeni redoslijed'), findsNothing);
    playlists.create('Druga lista');
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Promijeni redoslijed'));
    await tester.pumpAndSettle();
    await tester.timedDrag(
      find.byIcon(Icons.drag_handle).first,
      const Offset(0, 110),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(container.read(playlistsProvider).map((list) => list.name), [
      '',
      'Druga lista',
      'Prva lista',
    ]);
    await tester.tap(find.byTooltip('Gotovo'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.drag_handle), findsNothing);
    await tester.tap(find.text('Druga lista'));
    await tester.pumpAndSettle();
    expect(find.text('Playlista je prazna'), findsOneWidget);
  });

  testWidgets('sviraj sljedeće i popis onoga što slijedi', (tester) async {
    await openSongs(tester);
    await tester.tap(find.text('Prva'));
    await tester.pumpAndSettle();
    for (final row in [2, 1]) {
      await tester.tap(find.byTooltip('Više mogućnosti').at(row));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sviraj sljedeće'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Prva').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Što slijedi'));
    await tester.pumpAndSettle();
    expect(playback.upcoming.value, [testSongs[1], testSongs[2]]);

    await tester.tap(find.byTooltip('Makni iz reda').first);
    await tester.pumpAndSettle();
    expect(find.text('Druga'), findsNothing);
    await tester.tap(find.text('Treća'));
    await tester.pumpAndSettle();
    expect(playback.currentSong.value, testSongs[2]);
    expect(find.text('Nakon ove pjesme nema drugih'), findsOneWidget);
  });

  testWidgets('odabrani redoslijed vrijedi i za sviranje', (tester) async {
    library.found = [
      for (final song in testSongs)
        Song(id: song.id, uri: song.uri, title: song.title, addedAt: song.id),
    ];
    await openSongs(tester);
    await tester.tap(find.byTooltip('Redoslijed'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Najnovije prvo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sviraj sve'));
    expect(playback.queue.map((song) => song.id), [2, 1, 0]);
  });
}
