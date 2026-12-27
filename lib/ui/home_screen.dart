import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../library/song_order.dart';
import '../providers.dart';
import 'all_songs_view.dart';
import 'mini_player.dart';
import 'playlists_view.dart';
import 'settings_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const _playlists = 0;

  late final AppLifecycleListener _lifecycle;
  int _tab = _playlists;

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
    final onPlaylists = _tab == _playlists;
    return Scaffold(
      appBar: AppBar(
        title: Text(onPlaylists ? l10n.playlists : l10n.allSongs),
        actions: [
          if (onPlaylists)
            IconButton(
              tooltip: l10n.newPlaylist,
              onPressed: () => createPlaylist(context, ref),
              icon: const Icon(Icons.add),
            )
          else ...[
            PopupMenuButton<SongOrder>(
              tooltip: l10n.songOrder,
              icon: const Icon(Icons.sort),
              onSelected: ref.read(songOrderProvider.notifier).choose,
              itemBuilder: (_) => [
                for (final (order, label) in [
                  (SongOrder.title, l10n.orderTitle),
                  (SongOrder.artist, l10n.orderArtist),
                  (SongOrder.newest, l10n.orderNewest),
                ])
                  CheckedPopupMenuItem(
                    value: order,
                    checked: order == ref.read(songOrderProvider),
                    child: Text(label),
                  ),
              ],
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
        children: const [PlaylistsView(), AllSongsView()],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MiniPlayer(),
          NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (tab) {
              FocusScope.of(context).unfocus();
              setState(() => _tab = tab);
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
            ],
          ),
        ],
      ),
    );
  }
}
