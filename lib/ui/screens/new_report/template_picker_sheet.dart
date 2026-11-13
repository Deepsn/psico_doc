import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/auth_controller.dart';
import '../../../controllers/templates_controller.dart';
import '../../../models/report_template.dart';
import '../auth/auth_gate.dart';
import '../templates/templates_screen.dart';

/// Shows the psychologist's templates and returns the one they pick.
Future<ReportTemplate?> showTemplatePicker(BuildContext context) {
  return showModalBottomSheet<ReportTemplate>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => const _TemplatePickerSheet(),
  );
}

class _TemplatePickerSheet extends StatelessWidget {
  const _TemplatePickerSheet();

  @override
  Widget build(BuildContext context) {
    final templates = context.watch<TemplatesController>().templates;
    final theme = Theme.of(context);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                'Escolha um modelo de laudo',
                style: theme.textTheme.titleMedium,
              ),
            ),
            if (templates.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Nenhum modelo salvo.'),
              ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final template in templates)
                    ListTile(
                      leading: const Icon(Icons.article_outlined),
                      title: Text(template.name),
                      subtitle: template.description.isEmpty
                          ? null
                          : Text(template.description),
                      onTap: () => Navigator.of(context).pop(template),
                    ),
                ],
              ),
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  icon: const Icon(Icons.edit_note),
                  label: const Text('Gerenciar modelos'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const RequirePermission(
                        permission: AppPermissions.templates,
                        child: TemplatesScreen(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
