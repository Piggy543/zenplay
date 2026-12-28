import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../library/song.dart';
import '../library/song_search.dart';
import 'illustrations.dart';

/// Popis pjesama s poljem za pretragu iznad njega.
class SearchableSongs extends StatelessWidget {
  const SearchableSongs({
    super.key,
    required this.songs,
    required this.itemBuilder,
    this.header,
  });

  final List<Song> songs;

  /// Prvi redak popisa. Skriven je tijekom pretrage.
  final Widget? header;
  final Widget Function(BuildContext context, Song song) itemBuilder;

  @override
  Widget build(BuildContext context) => SearchableList(
    items: songs,
    textOf: songText,
    builder: (context, found, searching) {
      final header = searching ? null : this.header;
      final first = header == null ? 0 : 1;
      return ListView.builder(
        itemCount: found.length + first,
        itemBuilder: (context, index) =>
            index < first ? header : itemBuilder(context, found[index - first]),
      );
    },
  );
}

/// Polje za pretragu iznad popisa.
class SearchableList<T> extends StatefulWidget {
  const SearchableList({
    super.key,
    required this.items,
    required this.textOf,
    required this.builder,
  });

  final List<T> items;

  /// Tekst u kojem se traži.
  final String Function(T item) textOf;

  /// Crta pronađene stavke, a bez pretrage sve.
  final Widget Function(BuildContext context, List<T> found, bool searching)
  builder;

  @override
  State<SearchableList<T>> createState() => _SearchableListState<T>();
}

class _SearchableListState<T> extends State<SearchableList<T>> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ValueListenableBuilder(
      valueListenable: _query,
      builder: (context, query, _) {
        final found = search(widget.items, query.text, widget.textOf);
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                controller: _query,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: BorderSide.none,
                  ),
                  hintText: l10n.searchSongs,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: query.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: l10n.clearSearch,
                          onPressed: _query.clear,
                          icon: const Icon(Icons.close),
                        ),
                ),
                onTapOutside: (_) => FocusScope.of(context).unfocus(),
              ),
            ),
            Expanded(
              child: found.isEmpty
                  ? const _NothingFound()
                  : KeyedSubtree(
                      // Novi rezultati počinju od vrha.
                      key: ValueKey(query.text),
                      child: widget.builder(
                        context,
                        found,
                        query.text.isNotEmpty,
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

/// Pri vrhu, da ostane vidljivo iznad tipkovnice.
class _NothingFound extends StatelessWidget {
  const _NothingFound();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 16, 32, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(
            child: IllustrationView(Illustration.search, width: 190),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.searchEmpty,
            style: theme.textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.searchEmptyBody,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
