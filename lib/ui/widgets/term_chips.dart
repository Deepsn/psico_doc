import 'package:flutter/material.dart';

/// A wrap of chips, or a message when there are no terms.
class TermChips extends StatelessWidget {
  const TermChips({super.key, required this.terms, required this.emptyMessage});

  final List<String> terms;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (terms.isEmpty) return Text(emptyMessage);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [for (final term in terms) Chip(label: Text(term))],
    );
  }
}
