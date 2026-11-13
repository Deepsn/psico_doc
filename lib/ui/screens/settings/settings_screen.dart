import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/auth_controller.dart';
import '../../../controllers/gemma_model_controller.dart';
import '../../../controllers/settings_controller.dart';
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
            title: 'Modelo de linguagem (Gemma)',
            icon: Icons.memory,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Usar Gemma na análise e sumarização'),
                  subtitle: const Text(
                    'Desativado, o app usa apenas técnicas locais: regras, '
                    'TF-IDF e léxico clínico.',
                  ),
                  value: settings.useLanguageModel,
                  onChanged: (value) => settingsController.update(
                    settings.copyWith(useLanguageModel: value),
                  ),
                ),
                const Divider(height: 32),
                const _ModelManager(),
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
              'PsicoSíntese é o protótipo do sistema proposto em "Sistema '
              'Inteligente para Análise e Sumarização de Laudos Psicológicos '
              'utilizando Processamento de Linguagem Natural" (Medrado, Silva '
              'e Silva – Universidade Cruzeiro do Sul).\n\n'
              'É uma ferramenta de apoio e não substitui a análise clínica '
              'do(a) psicólogo(a).',
            ),
          ),
        ],
      ),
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
