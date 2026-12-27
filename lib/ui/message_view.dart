import 'package:material_ui/material_ui.dart';

/// Poruka preko cijelog ekrana, uz jedan mogući sljedeći korak.
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.picture,
    required this.title,
    this.body,
    required this.action,
    required this.onAction,
  });

  /// Crtež ili ikona.
  final Widget picture;
  final String title;
  final String? body;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            IconTheme.merge(
              data: IconThemeData(size: 56, color: theme.colorScheme.primary),
              child: picture,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            if (body case final body?) ...[
              const SizedBox(height: 8),
              Text(
                body,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(onPressed: onAction, child: Text(action)),
          ],
        ),
      ),
    );
  }
}
