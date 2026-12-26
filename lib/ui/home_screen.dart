import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../library/song_library.dart';
import '../providers.dart';
import 'message_view.dart';
import 'player_panel.dart';
import 'settings_screen.dart';
import 'song_list.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.read(permissionProvider.notifier).recheck(),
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
    final permission = ref.watch(permissionProvider);
    final granted = permission.value == MusicPermission.granted;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          if (granted)
            IconButton(
              tooltip: l10n.refresh,
              onPressed: () => ref.invalidate(songsProvider),
              icon: const Icon(Icons.refresh),
            ),
          IconButton(
            tooltip: l10n.settings,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: switch (permission.value) {
        null => const SizedBox.shrink(),
        MusicPermission.granted => const SongList(),
        MusicPermission.denied => MessageView(
          icon: Icons.library_music_outlined,
          title: l10n.permissionTitle,
          body: l10n.permissionBody,
          action: l10n.permissionAllow,
          onAction: () => ref.read(permissionProvider.notifier).request(),
        ),
        MusicPermission.blocked => MessageView(
          icon: Icons.library_music_outlined,
          title: l10n.permissionTitle,
          body: l10n.permissionBlockedBody,
          action: l10n.permissionOpenSettings,
          onAction: () => ref.read(songLibraryProvider).openSettings(),
        ),
      },
      bottomNavigationBar: const PlayerPanel(),
    );
  }
}
