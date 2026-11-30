import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/auth_controller.dart';
import '../../../controllers/gemma_model_controller.dart';
import '../../../controllers/patients_controller.dart';
import '../../../controllers/report_shares_controller.dart';
import '../../../controllers/settings_controller.dart';
import '../../../models/app_settings.dart';
import '../../../services/on_device_gemma.dart';
import '../../widgets/responsive_list_view.dart';
import '../../widgets/section_card.dart';
import '../auth/auth_gate.dart';
import '../templates/templates_screen.dart';
import 'change_password_dialog.dart';
import 'patient_sync_section.dart';
import 'shared_links_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settingsController = context.watch<SettingsController>();
    final settings = settingsController.settings;
    final canShare = context.watch<ReportSharesController>().canShare;
    final hasPassword = context.select<AuthController, bool>(
      (auth) => auth.hasPassword,
    );
    final canSyncPatients = context.select<PatientsController, bool>(
      (patients) => patients.canSync,
    );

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
                    'Desativado, o resumo é montado a partir das frases mais '
                    'relevantes do laudo e de um vocabulário clínico, sem IA.',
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
          if (canSyncPatients) const PatientSyncSection(),
          if (canShare)
            SectionCard(
              title: 'Compartilhamento',
              icon: Icons.share_outlined,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Links compartilhados'),
                subtitle: const Text(
                  'Veja e revogue os links enviados aos pacientes.',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => openSharedLinks(context),
              ),
            ),
          if (hasPassword)
            SectionCard(
              title: 'Conta',
              icon: Icons.manage_accounts_outlined,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Alterar senha'),
                subtitle: const Text('Defina uma nova senha de acesso.'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showChangePasswordDialog(context),
              ),
            ),
          const SectionCard(
            title: 'Sobre',
            icon: Icons.info_outline,
            child: Text(
              "PsicoDoc é um protótipo de aplicativo para auxiliar psicólogos a escrever laudos clínicos. Ele não substitui o julgamento profissional e não deve ser usado como única fonte de informação.",
            ),
          ),
        ],
      ),
    );
  }
}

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
            'Para usar a IA na nuvem, defina AI_MODEL no arquivo .env. '
            'Sem AI_API_URL, o app usa o proxy ai-proxy do Supabase.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}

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
          'O arquivo será apagado do dispositivo. Para usar a IA no dispositivo de novo, '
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
      return switch (gemmaModel.remoteStatus) {
        RemoteModelStatus.unchecked || RemoteModelStatus.checking => const Row(
          children: [
            SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 12),
            Text('Testando conexão com a IA…'),
          ],
        ),
        RemoteModelStatus.connected => Row(
          children: [
            Icon(Icons.cloud_done_outlined, color: Colors.green.shade600),
            const SizedBox(width: 12),
            const Text('Modelo configurado'),
          ],
        ),
        RemoteModelStatus.failed => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              gemmaModel.remoteErrorMessage ?? 'Erro desconhecido.',
              style: TextStyle(color: theme.colorScheme.error),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: gemmaModel.checkRemote,
              icon: const Icon(Icons.refresh),
              label: const Text('Testar novamente'),
            ),
          ],
        ),
      };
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
        Text('Modelo no dispositivo', style: theme.textTheme.titleSmall),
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
