import 'package:flutter/material.dart';

import '../breakpoints.dart';

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.tooltip,
  });

  final IconData icon;
  final String value;
  final String label;

  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final stacked = Breakpoints.isCompact(context);

    final avatar = CircleAvatar(
      radius: stacked ? 18 : 22,
      backgroundColor: colors.primaryContainer,
      foregroundColor: colors.onPrimaryContainer,
      child: Icon(icon, size: stacked ? 20 : null),
    );
    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          maxLines: stacked ? 2 : null,
          overflow: stacked ? TextOverflow.ellipsis : null,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );

    final card = Card(
      child: stacked
          ? Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [avatar, texts],
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                spacing: 14,
                children: [
                  avatar,
                  Expanded(child: texts),
                ],
              ),
            ),
    );

    final message = tooltip;
    return message == null ? card : Tooltip(message: message, child: card);
  }
}
