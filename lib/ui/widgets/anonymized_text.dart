import 'package:flutter/material.dart';

import '../../nlp/common/text_patterns.dart';

/// Selectable text with anonymization placeholders ([NOME_1]...) highlighted.
class AnonymizedText extends StatelessWidget {
  const AnonymizedText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final placeholderStyle = TextStyle(
      backgroundColor: colors.tertiaryContainer,
      color: colors.onTertiaryContainer,
      fontWeight: FontWeight.w600,
    );

    final spans = <TextSpan>[];
    var cursor = 0;
    for (final match in placeholderPattern.allMatches(text)) {
      spans
        ..add(TextSpan(text: text.substring(cursor, match.start)))
        ..add(TextSpan(text: match[0], style: placeholderStyle));
      cursor = match.end;
    }
    spans.add(TextSpan(text: text.substring(cursor)));

    return SelectableText.rich(
      TextSpan(children: spans),
      style: const TextStyle(height: 1.6),
    );
  }
}
