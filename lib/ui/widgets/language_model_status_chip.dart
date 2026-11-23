import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/gemma_model_controller.dart';
import '../../controllers/settings_controller.dart';

class LanguageModelStatusChip extends StatelessWidget {
  const LanguageModelStatusChip({
    super.key,
    this.onPressed,
    this.compact = false,
  });

  final VoidCallback? onPressed;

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
        ? switch (gemmaModel.remoteStatus) {
            RemoteModelStatus.unchecked || RemoteModelStatus.checking => (
              'Conectando à IA…',
              Icons.sync,
              colors.primary,
            ),
            RemoteModelStatus.connected => (
              'IA na nuvem',
              Icons.cloud_done_outlined,
              Colors.green.shade600,
            ),
            RemoteModelStatus.failed => (
              'IA na nuvem indisponível',
              Icons.cloud_off_outlined,
              colors.error,
            ),
          }
        : switch (gemmaModel.status) {
            GemmaModelStatus.checking => (
              'Verificando IA…',
              Icons.sync,
              colors.primary,
            ),
            GemmaModelStatus.notInstalled => (
              'IA não baixada',
              Icons.download_outlined,
              colors.outline,
            ),
            GemmaModelStatus.downloading => (
              'Baixando IA ${gemmaModel.downloadProgress}%',
              Icons.downloading,
              colors.primary,
            ),
            GemmaModelStatus.installed => (
              'IA no dispositivo',
              Icons.check_circle,
              Colors.green.shade600,
            ),
            GemmaModelStatus.failed => (
              'Erro na IA',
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
