import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/gemma_model_controller.dart';
import '../../controllers/settings_controller.dart';

/// Shows whether the language model (on-device Gemma or hosted) is ready.
class LanguageModelStatusChip extends StatelessWidget {
  const LanguageModelStatusChip({
    super.key,
    this.onPressed,
    this.compact = false,
  });

  final VoidCallback? onPressed;

  /// Shows only the icon (with the status as tooltip), for narrow screens.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isEnabled = context
        .watch<SettingsController>()
        .settings
        .useLanguageModel;
    final gemmaModel = context.watch<GemmaModelController>();
    final colors = Theme.of(context).colorScheme;

    final (label, iconData, color) = !isEnabled
        ? ('IA desativada', Icons.circle_outlined, colors.outline)
        : gemmaModel.isRemote
        ? ('IA na nuvem', Icons.cloud_done_outlined, Colors.green.shade600)
        : switch (gemmaModel.status) {
            GemmaModelStatus.checking => (
              'Verificando Gemma…',
              Icons.sync,
              colors.primary,
            ),
            GemmaModelStatus.notInstalled => (
              'Gemma não baixado',
              Icons.download_outlined,
              colors.outline,
            ),
            GemmaModelStatus.downloading => (
              'Baixando Gemma ${gemmaModel.downloadProgress}%',
              Icons.downloading,
              colors.primary,
            ),
            GemmaModelStatus.installed => (
              'Gemma no dispositivo',
              Icons.check_circle,
              Colors.green.shade600,
            ),
            GemmaModelStatus.failed => (
              'Erro no Gemma',
              Icons.error_outline,
              colors.error,
            ),
          };
    final icon = Icon(iconData, color: color, size: 18);

    if (compact) {
      return IconButton(tooltip: label, icon: icon, onPressed: onPressed);
    }
    return ActionChip(
      avatar: icon,
      label: Text(label),
      onPressed: onPressed,
      visualDensity: VisualDensity.compact,
    );
  }
}
