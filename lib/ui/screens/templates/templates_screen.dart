import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/auth_controller.dart';
import '../../../controllers/templates_controller.dart';
import '../../../models/report_template.dart';
import '../../widgets/responsive_list_view.dart';
import '../auth/auth_gate.dart';
import 'import_template_screen.dart';
import 'template_editor_screen.dart';

/// Lists the psychologist's laudo templates and lets them manage the list.
class TemplatesScreen extends StatelessWidget {
  const TemplatesScreen({super.key});

  void _openEditor(BuildContext context, [ReportTemplate? template]) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RequirePermission(
          permission: AppPermissions.templates,
          child: TemplateEditorScreen(template: template),
        ),
      ),
    );
  }

  void _openImport(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const RequirePermission(
          permission: AppPermissions.templates,
          child: ImportTemplateScreen(),
        ),
      ),
    );
  }

  Future<void> _confirmRemove(
    BuildContext context,
    ReportTemplate template,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir modelo?'),
        content: Text('O modelo "${template.name}" será excluído.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<TemplatesController>().remove(template);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TemplatesController>();
    final templates = controller.templates;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Modelos de laudo'),
        actions: [
          IconButton(
            tooltip: 'Importar documento para criar modelo com IA',
            icon: const Icon(Icons.upload_file),
            onPressed: () => _openImport(context),
          ),
          PopupMenuButton<VoidCallback>(
            tooltip: 'Mais opções',
            onSelected: (action) => action(),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: controller.restoreDefaults,
                child: const Text('Restaurar modelos padrão'),
              ),
            ],
          ),
          const AccountMenuButton(),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context),
        icon: const Icon(Icons.add),
        label: const Text('Novo modelo'),
      ),
      body: templates.isEmpty
          ? const Center(child: Text('Nenhum modelo salvo.'))
          : ResponsiveListView(
              maxContentWidth: 800,
              spacing: 8,
              children: [
                for (final template in templates)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.article_outlined),
                      title: Text(template.name),
                      subtitle: template.description.isEmpty
                          ? null
                          : Text(template.description),
                      onTap: () => _openEditor(context, template),
                      trailing: IconButton(
                        tooltip: 'Excluir modelo',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _confirmRemove(context, template),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
