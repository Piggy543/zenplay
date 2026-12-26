import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// Traži naziv playliste ili pjesme; `null` ako korisnik odustane.
Future<String?> showNameDialog(
  BuildContext context, {
  required String title,
  String initial = '',
  int maxLength = 60,
}) => showDialog<String>(
  context: context,
  builder: (_) =>
      _NameDialog(title: title, initial: initial, maxLength: maxLength),
);

class _NameDialog extends StatefulWidget {
  const _NameDialog({
    required this.title,
    required this.initial,
    required this.maxLength,
  });

  final String title;
  final String initial;
  final int maxLength;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isNotEmpty) Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: widget.maxLength,
        // Dugačak naziv vidi se cijeli.
        minLines: 1,
        maxLines: 4,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.done,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: l10n.playlistName),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        ValueListenableBuilder(
          valueListenable: _controller,
          builder: (context, value, _) => FilledButton(
            onPressed: value.text.trim().isEmpty ? null : _submit,
            child: Text(l10n.save),
          ),
        ),
      ],
    );
  }
}
