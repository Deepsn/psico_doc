import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../controllers/report_shares_controller.dart';
import '../../../models/analyzed_report.dart';
import '../../../models/report_share.dart';
import '../../widgets/share_link_tile.dart';

Future<void> showShareReportSheet(BuildContext context, AnalyzedReport report) {
  final shares = context.read<ReportSharesController>();
  if (!shares.isLoaded && !shares.isLoading) shares.load();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => ShareReportSheet(report: report),
  );
}

class ShareReportSheet extends StatefulWidget {
  const ShareReportSheet({super.key, required this.report});

  final AnalyzedReport report;

  @override
  State<ShareReportSheet> createState() => _ShareReportSheetState();
}

class _ShareReportSheetState extends State<ShareReportSheet> {
  var _validity = ShareValidity.month;
  ReportShare? _created;
  String? _error;

  Future<void> _create() async {
    final shares = context.read<ReportSharesController>();
    setState(() => _error = null);
    final result = await shares.create(widget.report, _validity);
    if (!mounted) return;
    final share = result.share;
    if (share == null) {
      setState(() => _error = result.error);
      return;
    }
    await Clipboard.setData(
      ClipboardData(text: shares.linkFor(share).toString()),
    );
    if (mounted) setState(() => _created = share);
  }

  void _showError(String error) => setState(() => _error = error);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final shares = context.watch<ReportSharesController>();
    final creating = shares.isCreating(widget.report);
    final created = _created;
    final reportShares = [
      for (final share in shares.sharesFor(widget.report))
        if (share.token != created?.token) share,
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Text(
            'Compartilhar com o paciente',
            style: theme.textTheme.titleLarge,
          ),
          const Text(
            'Gere um link único para o paciente ver o resumo, os pontos-chave, '
            'os sintomas e os temas desta análise. O texto do laudo e os dados '
            'estruturados não são enviados.',
          ),
          Text(
            'Qualquer pessoa com o link poderá ver esse conteúdo até a data de '
            'validade. Você pode revogar o link a qualquer momento.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 200,
                child: DropdownButtonFormField<ShareValidity>(
                  initialValue: _validity,
                  decoration: const InputDecoration(
                    labelText: 'Validade do link',
                  ),
                  items: [
                    for (final validity in ShareValidity.values)
                      DropdownMenuItem(
                        value: validity,
                        child: Text(validity.label),
                      ),
                  ],
                  onChanged: creating
                      ? null
                      : (value) => setState(() => _validity = value!),
                ),
              ),
              FilledButton.icon(
                onPressed: creating ? null : _create,
                icon: creating
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add_link),
                label: Text(creating ? 'Gerando…' : 'Gerar link'),
              ),
            ],
          ),
          if (_error case final error?)
            Text(error, style: TextStyle(color: colors.error)),
          if (created != null)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Link copiado para a área de transferência',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  ShareLinkTile(
                    share: created,
                    onError: _showError,
                    onRevoked: () {
                      if (mounted) setState(() => _created = null);
                    },
                  ),
                ],
              ),
            ),
          const Divider(height: 8),
          Text('Links deste laudo', style: theme.textTheme.titleSmall),
          if (!shares.isLoaded && shares.isLoading)
            const Center(child: CircularProgressIndicator())
          else if (!shares.isLoaded && shares.loadError != null)
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Text(
                    shares.loadError!,
                    style: TextStyle(color: colors.error),
                  ),
                ),
                TextButton(
                  onPressed: shares.load,
                  child: const Text('Tentar novamente'),
                ),
              ],
            )
          else if (reportShares.isEmpty)
            Text(
              created == null
                  ? 'Nenhum link gerado para este laudo.'
                  : 'Nenhum outro link gerado para este laudo.',
              style: TextStyle(color: colors.onSurfaceVariant),
            )
          else
            for (final share in reportShares)
              ShareLinkTile(share: share, onError: _showError),
        ],
      ),
    );
  }
}
