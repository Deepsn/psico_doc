import 'package:flutter/material.dart';

/// Horizontal bars showing how many reports mention each term.
class FrequencyBars extends StatelessWidget {
  const FrequencyBars({
    super.key,
    required this.entries,
    required this.total,
    required this.emptyMessage,
  });

  /// Term → number of reports, most frequent first.
  final List<MapEntry<String, int>> entries;

  /// Number of reports, used as the full length of a bar.
  final int total;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (entries.isEmpty) {
      return Text(emptyMessage, style: theme.textTheme.bodyMedium);
    }

    return Column(
      children: [
        for (final MapEntry(key: term, value: count) in entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(term)),
                    Text(
                      '$count de $total',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: count / total,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
