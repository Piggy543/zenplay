import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../library/song_order.dart';

/// Ponuđeni redoslijedi pjesama. Uz [current] kvačica pokazuje odabrani.
class SongOrderMenu extends StatelessWidget {
  const SongOrderMenu({
    super.key,
    required this.tooltip,
    required this.onSelected,
    this.current,
  });

  final String tooltip;
  final ValueChanged<SongOrder> onSelected;
  final SongOrder? current;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopupMenuButton<SongOrder>(
      tooltip: tooltip,
      icon: const Icon(Icons.sort),
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final (order, label) in [
          (SongOrder.title, l10n.orderTitle),
          (SongOrder.artist, l10n.orderArtist),
          (SongOrder.newest, l10n.orderNewest),
        ])
          if (current == null)
            PopupMenuItem(value: order, child: Text(label))
          else
            CheckedPopupMenuItem(
              value: order,
              checked: order == current,
              child: Text(label),
            ),
      ],
    );
  }
}
