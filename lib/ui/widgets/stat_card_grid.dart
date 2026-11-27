import 'package:flutter/material.dart';

class StatCardGrid extends StatelessWidget {
  const StatCardGrid({super.key, required this.cards});

  final List<Widget> cards;

  static const _spacing = 16.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = switch (constraints.maxWidth) {
          > 860 => 4,
          > 420 => 2,
          _ => 1,
        };
        final cardWidth =
            (constraints.maxWidth - _spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: _spacing,
          runSpacing: _spacing,
          children: [
            for (final card in cards) SizedBox(width: cardWidth, child: card),
          ],
        );
      },
    );
  }
}
