import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../library/song_order.dart';
import '../playlists/playlists.dart';
import '../providers.dart';
import 'all_songs_view.dart';
import 'artists_view.dart';
import 'mini_player.dart';
import 'playlists_view.dart';
import 'settings_screen.dart';
import 'song_order_menu.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const _playlists = 0;
  static const _songs = 1;

  late final AppLifecycleListener _lifecycle;
  int _tab = _playlists;
  bool _reordering = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        ref.read(permissionProvider.notifier).recheck();
        // U međuvremenu je mogla stići nova pjesma.
        ref.invalidate(songsProvider);
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final canReorder =
        ref.watch(playlistsProvider).where((list) => !list.isFavorites).length >
        1;
    final reordering = _reordering && canReorder;
    final titles = [l10n.playlists, l10n.allSongs, l10n.artists];
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_tab]),
        actions: [
          if (_tab == _playlists) ...[
            if (canReorder)
              IconButton(
                tooltip: reordering ? l10n.done : l10n.reorderPlaylists,
                onPressed: () => setState(() => _reordering = !reordering),
                icon: Icon(reordering ? Icons.check : Icons.swap_vert),
              ),
            IconButton(
              tooltip: l10n.newPlaylist,
              onPressed: () => createPlaylist(context, ref),
              icon: const Icon(Icons.add),
            ),
          ] else if (_tab == _songs) ...[
            SongOrderMenu(
              tooltip: l10n.songOrder,
              current: ref.watch(songOrderProvider),
              onSelected: ref.read(songOrderProvider.notifier).choose,
            ),
            IconButton(
              tooltip: l10n.refresh,
              onPressed: () => ref.invalidate(songsProvider),
              icon: const Icon(Icons.refresh),
            ),
          ],
          IconButton(
            tooltip: l10n.settings,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      // Pretraga i mjesto u popisu ostaju i nakon promjene kartice.
      body: IndexedStack(
        index: _tab,
        children: [
          PlaylistsView(reordering: reordering),
          const AllSongsView(),
          const ArtistsView(),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MiniPlayer(),
          NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (tab) {
              FocusScope.of(context).unfocus();
              setState(() {
                _tab = tab;
                _reordering = false;
              });
            },
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.queue_music),
                label: l10n.playlists,
              ),
              NavigationDestination(
                icon: const Icon(Icons.music_note),
                label: l10n.allSongs,
              ),
              NavigationDestination(
                icon: const Icon(Icons.person),
                label: l10n.artists,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
