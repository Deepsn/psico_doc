import 'package:flutter/material.dart';

import '../../models/semantic_analysis.dart';

/// Shows which technique produced an analysis (Gemma or local NLP).
class EngineBadge extends StatelessWidget {
  const EngineBadge({super.key, required this.analysis});

  final SemanticAnalysis analysis;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isGemma = analysis.engine == AnalysisEngine.gemma;
    final label = [analysis.engine.label, ?analysis.modelName].join(' · ');

    return Chip(
      avatar: Icon(
        isGemma ? Icons.auto_awesome : Icons.rule,
        size: 18,
        color: colors.onTertiaryContainer,
      ),
      label: Text(label),
      backgroundColor: colors.tertiaryContainer,
      labelStyle: TextStyle(color: colors.onTertiaryContainer),
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
    );
  }
}
