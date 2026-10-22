import 'package:flutter/material.dart';

import '../../nlp/analysis_pipeline.dart';

/// Lists the pipeline stages, marking finished, running and pending ones.
class PipelineProgress extends StatelessWidget {
  const PipelineProgress({
    super.key,
    required this.currentStage,
    required this.usesLanguageModel,
  });

  final PipelineStage currentStage;

  /// When true, warns that the semantic stage may take a while.
  final bool usesLanguageModel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        for (final stage in PipelineStage.values)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: SizedBox.square(
              dimension: 28,
              child: _StageIcon(stage: stage, currentStage: currentStage),
            ),
            title: Text(stage.title),
            subtitle: Text(
              stage == PipelineStage.semanticAnalysis && usesLanguageModel
                  ? '${stage.description} com Gemma no dispositivo – '
                        'pode levar alguns minutos'
                  : stage.description,
            ),
            titleTextStyle: stage == currentStage
                ? theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.primary,
                  )
                : theme.textTheme.titleSmall,
          ),
      ],
    );
  }
}

class _StageIcon extends StatelessWidget {
  const _StageIcon({required this.stage, required this.currentStage});

  final PipelineStage stage;
  final PipelineStage currentStage;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    if (stage.index < currentStage.index) {
      return Icon(Icons.check_circle, color: colors.primary);
    }
    if (stage == currentStage) {
      return const Padding(
        padding: EdgeInsets.all(4),
        child: CircularProgressIndicator(strokeWidth: 3),
      );
    }
    return Icon(Icons.radio_button_unchecked, color: colors.outline);
  }
}
