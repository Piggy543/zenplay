import 'package:material_ui/material_ui.dart';

/// Ručka kojom se redak popisa povlači na novo mjesto.
class DragHandle extends StatelessWidget {
  const DragHandle(this.index, {super.key});

  final int index;

  @override
  Widget build(BuildContext context) => ReorderableDragStartListener(
    index: index,
    child: const SizedBox(
      width: 36,
      height: 48,
      child: Icon(Icons.drag_handle),
    ),
  );
}
