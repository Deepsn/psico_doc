import 'package:flutter/material.dart';

class StatCardGrid extends StatelessWidget {
  const StatCardGrid({super.key, required this.cards});

  final List<Widget> cards;

  static const _spacing = 12.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = switch (constraints.maxWidth) {
          > 860 => 4,
          > 280 => 2,
          _ => 1,
        };
        final cardWidth =
            (constraints.maxWidth - _spacing * (columns - 1)) / columns;

        return Column(
          spacing: _spacing,
          children: [
            for (var start = 0; start < cards.length; start += columns)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: _spacing,
                  children: [
                    for (final card in cards.skip(start).take(columns))
                      SizedBox(width: cardWidth, child: card),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
