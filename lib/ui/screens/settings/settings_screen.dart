import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/auth_controller.dart';
import '../../../controllers/gemma_model_controller.dart';
import '../../../controllers/settings_controller.dart';
import '../../../models/app_settings.dart';
import '../../../services/on_device_gemma.dart';
import '../../widgets/responsive_list_view.dart';
import '../../widgets/section_card.dart';
import '../auth/auth_gate.dart';
import '../templates/templates_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settingsController = context.watch<SettingsController>();
    final settings = settingsController.settings;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Configurações'),
        actions: const [AccountMenuButton(), SizedBox(width: 8)],
      ),
      body: ResponsiveListView(
        maxContentWidth: 800,
        children: [
          SectionCard(
            title: 'Modelo de linguagem',
            icon: Icons.memory,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Usar IA na análise e sumarização'),
                  subtitle: const Text(
                    'Desativado, o app usa apenas técnicas locais: regras, '
                    'TF-IDF e léxico clínico.',
                  ),
                  value: settings.useLanguageModel,
                  onChanged: (value) => settingsController.update(
                    settings.copyWith(useLanguageModel: value),
                  ),
                ),
                if (settings.useLanguageModel) ...[
                  const Divider(height: 32),
                  const _SourcePicker(),
                  const SizedBox(height: 24),
                  const _ModelManager(),
                ],
              ],
            ),
          ),
          SectionCard(
            title: 'Modelos de laudo',
            icon: Icons.article_outlined,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Gerenciar modelos'),
              subtitle: const Text(
                'Crie e edite as estruturas usadas ao escrever um novo laudo.',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const RequirePermission(
                    permission: AppPermissions.templates,
                    child: TemplatesScreen(),
                  ),
                ),
              ),
            ),
          ),
          const SectionCard(
            title: 'Sobre',
            icon: Icons.info_outline,
            child: Text(
              "PsicoSíntese é um protótipo de aplicativo para auxiliar psicólogos a escrever laudos clínicos. Ele não substitui o julgamento profissional e não deve ser usado como única fonte de informação.",
            ),
          ),
        ],
      ),
    );
  }
}

/// Lets the user choose between Gemma on the device and the cloud API.
class _SourcePicker extends StatelessWidget {
  const _SourcePicker();

  @override
  Widget build(BuildContext context) {
    final settingsController = context.watch<SettingsController>();
    final gemmaModel = context.watch<GemmaModelController>();
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Onde a IA é executada', style: theme.textTheme.titleSmall),
        const SizedBox(height: 12),
        SegmentedButton<LanguageModelSource>(
          segments: [
            const ButtonSegment(
              value: LanguageModelSource.onDevice,
              icon: Icon(Icons.phone_android),
              label: Text('No dispositivo'),
            ),
            ButtonSegment(
              value: LanguageModelSource.cloud,
              icon: const Icon(Icons.cloud_outlined),
              label: const Text('Na nuvem'),
              enabled: gemmaModel.isRemoteAvailable,
            ),
          ],
          selected: {
            gemmaModel.isRemote
                ? LanguageModelSource.cloud
                : LanguageModelSource.onDevice,
          },
          onSelectionChanged: (selection) => settingsController.update(
            settingsController.settings.copyWith(
              languageModelSource: selection.single,
            ),
          ),
        ),
        if (!gemmaModel.isRemoteAvailable) ...[
          const SizedBox(height: 8),
          Text(
            'Para usar a IA na nuvem, defina AI_API_URL, AI_API_KEY e '
            'AI_MODEL no arquivo .env.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}

/// Shows the model's state and the matching action: download, cancel or
/// remove.
class _ModelManager extends StatelessWidget {
  const _ModelManager();

  Future<void> _confirmRemove(
    BuildContext context,
    GemmaModelController gemmaModel,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remover modelo?'),
        content: const Text(
          'O arquivo será apagado do dispositivo. Para usar o Gemma de novo, '
          'será preciso baixá-lo outra vez.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (confirmed == true) await gemmaModel.remove();
  }

  @override
  Widget build(BuildContext context) {
    final gemmaModel = context.watch<GemmaModelController>();
    final theme = Theme.of(context);

    if (gemmaModel.isRemote) {
      final remote = gemmaModel.remote!;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(remote.model, style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(
            'Executado na nuvem (${remote.host}), configurado em AI_API_URL '
            'no arquivo .env. Os laudos são anonimizados antes do envio, mas '
            'o texto anonimizado sai do dispositivo.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(Icons.cloud_done_outlined, color: Colors.green.shade600),
              const SizedBox(width: 12),
              const Text('API configurada'),
            ],
          ),
        ],
      );
    }

    final Widget statusAndAction = switch (gemmaModel.status) {
      GemmaModelStatus.checking => const LinearProgressIndicator(),
      GemmaModelStatus.notInstalled => FilledButton.icon(
        onPressed: gemmaModel.download,
        icon: const Icon(Icons.download),
        label: const Text('Baixar modelo (${OnDeviceGemma.downloadSize})'),
      ),
      GemmaModelStatus.downloading => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LinearProgressIndicator(value: gemmaModel.downloadProgress / 100),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text('Baixando… ${gemmaModel.downloadProgress}%'),
              ),
              TextButton(
                onPressed: gemmaModel.cancelDownload,
                child: const Text('Cancelar'),
              ),
            ],
          ),
        ],
      ),
      GemmaModelStatus.installed => Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Icon(Icons.check_circle, color: Colors.green.shade600),
          Text(_installedLabel(gemmaModel.gemma)),
          OutlinedButton.icon(
            onPressed: () => _confirmRemove(context, gemmaModel),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Remover modelo'),
          ),
        ],
      ),
      GemmaModelStatus.failed => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            gemmaModel.errorMessage ?? 'Erro desconhecido.',
            style: TextStyle(color: theme.colorScheme.error),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: gemmaModel.download,
            icon: const Icon(Icons.refresh),
            label: const Text('Tentar novamente'),
          ),
        ],
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(OnDeviceGemma.modelName, style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(
          'Executado no próprio dispositivo (LiteRT-LM): o texto dos laudos '
          'não é enviado a nenhum servidor. O download é feito uma única vez '
          '(${OnDeviceGemma.downloadSize}); prefira uma rede Wi-Fi. No '
          'Android, permita as notificações: o download continua com uma '
          'notificação de progresso, mesmo fora do app.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        statusAndAction,
      ],
    );
  }

  String _installedLabel(OnDeviceGemma gemma) {
    final backend = gemma.activeBackend;
    return backend == null
        ? 'Modelo instalado'
        : 'Modelo instalado · executando em ${backend.name.toUpperCase()}';
  }
}
