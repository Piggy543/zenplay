import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../home_widget/home_widget_link.dart';
import '../l10n/app_localizations.dart';
import '../providers.dart';
import 'backup_tiles.dart';
import 'theme_choice.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.read(quietProvider).refresh(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _setQuiet(bool value) async {
    final quiet = ref.read(quietProvider);
    if (await quiet.setEnabled(value) || !mounted) return;
    final open = await showDialog<bool>(
      context: context,
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        return AlertDialog(
          title: Text(l10n.quietAccessTitle),
          content: Text(l10n.quietAccessBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.quietAccessOpen),
            ),
          ],
        );
      },
    );
    if (open ?? false) await quiet.requestAccess();
  }

  Future<void> _addWidget() async {
    final messenger = ScaffoldMessenger.of(context);
    final manually = AppLocalizations.of(context).addWidgetManually;
    if (await HomeWidgetLink.add()) return;
    messenger.showSnackBar(SnackBar(content: Text(manually)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final quiet = ref.watch(quietProvider);
    final timer = ref.watch(sleepTimerProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        children: [
          ValueListenableBuilder(
            valueListenable: quiet.enabled,
            builder: (context, enabled, _) => SwitchListTile(
              secondary: const Icon(Icons.notifications_paused_outlined),
              title: Text(l10n.quietTitle),
              subtitle: Text(
                quiet.supported ? l10n.quietBody : l10n.quietUnsupported,
              ),
              value: enabled,
              onChanged: quiet.supported ? _setQuiet : null,
            ),
          ),
          ValueListenableBuilder(
            valueListenable: timer.fadeOut,
            builder: (context, enabled, _) => SwitchListTile(
              secondary: const Icon(Icons.volume_down_outlined),
              title: Text(l10n.fadeOutTitle),
              subtitle: Text(l10n.fadeOutBody),
              value: enabled,
              onChanged: (value) => timer.fadeOut.value = value,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
            child: Text(
              l10n.theme,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: [
                for (final (mode, label) in [
                  (ThemeMode.system, l10n.themeSystem),
                  (ThemeMode.light, l10n.themeLight),
                  (ThemeMode.dark, l10n.themeDark),
                ])
                  ButtonSegment(value: mode, label: Text(label)),
              ],
              selected: {ref.watch(themeChoiceProvider)},
              onSelectionChanged: (selection) => ref
                  .read(themeChoiceProvider.notifier)
                  .choose(selection.single),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
            child: Text(
              l10n.backup,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const BackupTiles(),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.widgets_outlined),
            title: Text(l10n.addWidget),
            subtitle: Text(l10n.addWidgetBody),
            onTap: _addWidget,
          ),
        ],
      ),
    );
  }
}
